<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Accommodation;
use App\Models\AccommodationType;
use App\Models\Category;
use App\Models\District;
use App\Models\State;
use App\Models\Taluka;
use App\Models\User;
use App\Models\Village;
use App\Services\AdminContentForms;
use App\Services\AdminContentPhotos;
use App\Services\AdminVillagerAssignments;
use App\Services\ContentOwnership;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\Rule;
use Illuminate\View\View;

class AccommodationController extends Controller
{
    public function index(Request $request): View
    {
        $filters = $request->validate([
            'search' => ['nullable', 'string', 'max:100'],
            'status' => ['nullable', Rule::in(['pending', 'approved', 'deapproved', 'deactivated'])],
            'state_id' => ['nullable', 'integer', Rule::exists('states', 'id')],
        ]);

        return view('admin.accommodations.index', [
            'accommodations' => Accommodation::query()->with(['accommodationType:id,name', 'taluka:id,name,state_id,district_id', 'taluka.district:id,name', 'taluka.state:id,name', 'villages:id,name,state,district', 'contacts', 'photos'])
                ->when($filters['search'] ?? null, fn ($query, $search) => $query->where('name', 'like', '%'.$search.'%'))
                ->when($filters['status'] ?? null, fn ($query, $status) => $query->where('status', $status))
                ->when($filters['state_id'] ?? null, fn ($query, $stateId) => $query->whereHas('villages', fn ($villages) => $villages->where('state_id', $stateId)))
                ->latest('id')->paginate(15)->withQueryString(),
            'filters' => $filters,
            'states' => State::query()->orderBy('name')->get(['id', 'name']),
            'admin' => $request->attributes->get('admin_identity')['user'],
        ]);
    }

    public function create(Request $request): View
    {
        return view('admin.accommodations.form', $this->formData($request));
    }

    public function store(Request $request, AdminContentPhotos $photos): RedirectResponse
    {
        $data = $this->validatedAccommodation($request);
        $photoData = $photos->validate($request);
        try {
            $accommodation = DB::transaction(function () use ($data, $request, $photos, $photoData): Accommodation {
                $accommodation = new Accommodation;
                $accommodation->fill($data['attributes']);
                $accommodation->forceFill(['created_by' => $request->attributes->get('admin_identity')['user']->id])->save();
                $accommodation->contacts()->createMany(array_map(fn (string $number): array => ['number' => $number], $data['contact_numbers']));
                $accommodation->villages()->sync($data['village_ids']);
                $accommodation->villagers()->sync($data['villager_ids']);
                $photos->save($accommodation, $photoData);
                $accommodation->refresh();
                $this->changeStatus($request->attributes->get('admin_identity')['user'], $accommodation, ['pending'], 'approved', $accommodation->version);
                Log::info('Accommodation added and approved.', ['accommodation_id' => $accommodation->id, 'admin_id' => $accommodation->created_by]);

                return $accommodation;
            }, 3);
        } catch (\Throwable $exception) {
            $photos->cleanup();
            throw $exception;
        }

        return redirect()->route('admin.accommodations.show', $accommodation)->with('status', 'Accommodation added and approved.');
    }

    public function show(Request $request, Accommodation $accommodation): View
    {
        return view('admin.accommodations.show', [
            'accommodation' => $accommodation->load(['accommodationType', 'taluka.district', 'taluka.state', 'villages', 'contacts', 'villagers.user', 'reviewer', 'photos']),
            'reviews' => DB::table('accommodation_reviews')->where('accommodation_id', $accommodation->id)->orderByDesc('version')->get(),
            'admin' => $request->attributes->get('admin_identity')['user'],
        ]);
    }

    public function edit(Request $request, Accommodation $accommodation): View
    {
        return view('admin.accommodations.form', [...$this->formData($request), 'accommodation' => $accommodation->load(['taluka', 'villages', 'villagers', 'contacts', 'photos'])]);
    }

    public function update(Request $request, Accommodation $accommodation, AdminContentPhotos $photos): RedirectResponse
    {
        $data = $this->validatedAccommodation($request, $accommodation);
        $photoData = $photos->validate($request, $accommodation);
        try {
            $removedPaths = DB::transaction(function () use ($accommodation, $data, $request, $photos, $photoData): array {
                $locked = Accommodation::query()->whereKey($accommodation->id)->lockForUpdate()->firstOrFail();
                abort_unless($locked->version === $request->integer('version'), 409, 'This accommodation has changed. Reload it before editing.');
                $locked->fill($data['attributes']);
                $locked->forceFill(['version' => $locked->version + 1])->save();
                $locked->contacts()->delete();
                $locked->contacts()->createMany(array_map(fn (string $number): array => ['number' => $number], $data['contact_numbers']));
                $locked->villages()->sync($data['village_ids']);
                $locked->villagers()->sync($data['villager_ids']);
                $removedPaths = $photos->updateExisting($locked->load('photos'), $photoData);
                $photos->save($locked, $photoData);
                Log::info('Accommodation updated by admin.', ['accommodation_id' => $locked->id, 'admin_id' => $request->attributes->get('admin_identity')['user']->id, 'status' => $locked->status, 'version' => $locked->version]);

                return $removedPaths;
            }, 3);
        } catch (\Throwable $exception) {
            $photos->cleanup();
            throw $exception;
        }
        Storage::disk('local')->delete($removedPaths);

        return redirect()->route('admin.accommodations.show', $accommodation)->with('status', 'Accommodation updated. Approval status is unchanged.');
    }

    public function approve(Request $request, Accommodation $accommodation): RedirectResponse
    {
        return $this->transition($request, $accommodation, ['pending', 'deapproved'], 'approved');
    }

    public function deapprove(Request $request, Accommodation $accommodation): RedirectResponse
    {
        return $this->transition($request, $accommodation, ['approved'], 'deapproved');
    }

    public function deactivate(Request $request, Accommodation $accommodation): RedirectResponse
    {
        return $this->transition($request, $accommodation, ['pending', 'approved', 'deapproved'], 'deactivated');
    }

    public function reactivate(Request $request, Accommodation $accommodation): RedirectResponse
    {
        return $this->transition($request, $accommodation, ['deactivated'], 'approved')->with('status', 'Accommodation reactivated.');
    }

    /** @return array<string, mixed> */
    private function formData(Request $request): array
    {
        return [
            'states' => State::query()->where('status', 'active')->orderBy('name')->get(['id', 'name']),
            'districts' => District::query()->where('status', 'active')->orderBy('name')->get(['id', 'state_id', 'name']),
            'talukas' => Taluka::query()->where('status', 'active')->orderBy('name')->get(['id', 'state_id', 'district_id', 'name']),
            'villages' => Village::query()->active()->whereNotNull('state_id')->whereNotNull('district_id')->orderBy('name')->get(['id', 'name', 'district_id']),
            'villagers' => app(AdminVillagerAssignments::class)->options(),
            'accommodationTypes' => AccommodationType::query()->where('status', 'active')->orderBy('name')->get(['id', 'name']),
            'admin' => $request->attributes->get('admin_identity')['user'],
        ];
    }

    /** @return array{attributes: array<string, mixed>, contact_numbers: list<string>} */
    private function validatedAccommodation(Request $request, ?Accommodation $accommodation = null): array
    {
        return app(AdminContentForms::class)->accommodation($request, $accommodation);
    }

    /** @param list<string> $from */
    private function transition(Request $request, Accommodation $accommodation, array $from, string $to): RedirectResponse
    {
        abort_if(array_diff(array_keys($request->except('_token')), ['version']) !== [], 422);
        $request->validate(['version' => ['required', 'integer', 'min:1']]);
        $this->changeStatus($request->attributes->get('admin_identity')['user'], $accommodation, $from, $to, $request->integer('version'));

        return redirect()->route('admin.accommodations.show', $accommodation)->with('status', 'Accommodation '.($to === 'deapproved' ? 'disapproved' : $to).'.');
    }

    /** @param list<string> $from */
    private function changeStatus(User $admin, Accommodation $accommodation, array $from, string $to, int $expectedVersion): void
    {
        DB::transaction(function () use ($admin, $accommodation, $from, $to, $expectedVersion): void {
            $locked = Accommodation::query()->whereKey($accommodation->id)->lockForUpdate()->firstOrFail();
            abort_unless($locked->version === $expectedVersion && in_array($locked->status, $from, true), 409, 'This accommodation has changed. Reload it before continuing.');
            if ($to === 'approved') {
                app(ContentOwnership::class)->assertPublishable($locked);
                abort_unless(Category::query()->active()->whereKey($locked->category_id)->lockForUpdate()->first(), 409, 'The listing category is inactive.');
                abort_unless(AccommodationType::query()->where('status', 'active')->whereKey($locked->accommodation_type_id)->lockForUpdate()->first(), 409, 'The accommodation type is inactive.');
                $villages = $locked->villages()->lockForUpdate()->get();
                abort_if($villages->isEmpty(), 409, 'Select at least one village before approving this accommodation.');
                abort_unless($villages->every(fn (Village $village): bool => $village->status === 'active'), 409, 'A selected village is inactive.');
                $location = $villages->first();
                abort_unless($location->state_id && $location->district_id
                    && $villages->every(fn (Village $village): bool => $village->state_id === $location->state_id && $village->district_id === $location->district_id), 409, 'Selected villages must share an active district.');
                abort_unless(District::query()->whereKey($location->district_id)->where('state_id', $location->state_id)->where('status', 'active')->lockForUpdate()->first(), 409, 'The selected district is inactive.');
                abort_unless(State::query()->whereKey($location->state_id)->where('status', 'active')->lockForUpdate()->first(), 409, 'The selected state is inactive.');
                if ($locked->taluka_id !== null) {
                    abort_unless(Taluka::query()->whereKey($locked->taluka_id)->where('state_id', $location->state_id)->where('district_id', $location->district_id)->where('status', 'active')->lockForUpdate()->first(), 409, 'The selected Taluka/Block is inactive or outside the selected district.');
                }
            }
            DB::table('accommodation_reviews')->insert([
                'accommodation_id' => $locked->id,
                'version' => $locked->version,
                'decision' => $to,
                'reviewed_by' => $admin->id,
                'created_at' => now(),
            ]);
            $locked->forceFill([
                'status' => $to,
                'version' => $locked->version + 1,
                'reviewed_by' => $to === 'deactivated' ? $locked->reviewed_by : $admin->id,
                'reviewed_at' => $to === 'deactivated' ? $locked->reviewed_at : now(),
                'deactivated_by' => $to === 'deactivated' ? $admin->id : null,
                'deactivated_at' => $to === 'deactivated' ? now() : null,
            ])->save();
            Log::info('Accommodation status changed.', ['accommodation_id' => $locked->id, 'status' => $to, 'admin_id' => $admin->id, 'version' => $locked->version]);
        }, 3);
    }
}
