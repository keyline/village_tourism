<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Attraction;
use App\Models\AttractionType;
use App\Models\District;
use App\Models\State;
use App\Models\User;
use App\Models\Village;
use App\Services\AdminContentForms;
use App\Services\AdminContentPhotos;
use App\Services\AdminVillagerAssignments;
use App\Services\AttractionTypeSelection;
use App\Services\ContentOwnership;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\Rule;
use Illuminate\View\View;

class AttractionController extends Controller
{
    public function index(Request $request): View
    {
        $filters = $request->validate([
            'search' => ['nullable', 'string', 'max:100'],
            'status' => ['nullable', Rule::in(['pending', 'approved', 'deapproved', 'deactivated'])],
            'state_id' => ['nullable', 'integer', Rule::exists('states', 'id')],
        ]);

        return view('admin.attractions.index', [
            'attractions' => Attraction::query()->with(['villages:id,name,district,state', 'photos'])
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
        return view('admin.attractions.form', $this->formData($request));
    }

    public function store(Request $request, AdminContentPhotos $photos, AttractionTypeSelection $typeSelection): RedirectResponse
    {
        $data = $this->validatedAttraction($request);
        $photoData = $photos->validate($request);
        try {
            $attraction = DB::transaction(function () use ($data, $request, $photos, $photoData, $typeSelection): Attraction {
                $data['attributes']['types'] = $typeSelection->types($data['attributes']['types'] ?? [], $data['new_attraction_type_name']);
                $attraction = new Attraction;
                $attraction->fill($data['attributes']);
                $attraction->forceFill(['created_by' => $request->attributes->get('admin_identity')['user']->id])->save();
                $attraction->villages()->sync($data['village_ids']);
                $attraction->villagers()->sync($data['villager_ids']);
                $photos->save($attraction, $photoData);
                $attraction->forceFill(['photo_collected_status' => $attraction->photos()->exists() ? 1 : 0])->save();
                $attraction->refresh();
                $this->changeStatus($request->attributes->get('admin_identity')['user'], $attraction, ['pending'], 'approved', $attraction->version);
                Log::info('Attraction added and approved.', ['attraction_id' => $attraction->id, 'admin_id' => $attraction->created_by]);

                return $attraction;
            }, 3);
        } catch (\Throwable $exception) {
            $photos->cleanup();
            throw $exception;
        }

        return redirect()->route('admin.attractions.show', $attraction)->with('status', 'Attraction added and approved.');
    }

    public function show(Request $request, Attraction $attraction): View
    {
        return view('admin.attractions.show', [
            'attraction' => $attraction->load(['villages', 'villagers.user', 'reviewer', 'photos']),
            'reviews' => DB::table('attraction_reviews')->where('attraction_id', $attraction->id)->orderByDesc('version')->get(),
            'admin' => $request->attributes->get('admin_identity')['user'],
        ]);
    }

    public function edit(Request $request, Attraction $attraction): View
    {
        return view('admin.attractions.form', [...$this->formData($request), 'attraction' => $attraction->load(['villages', 'villagers', 'photos'])]);
    }

    public function update(Request $request, Attraction $attraction, AdminContentPhotos $photos, AttractionTypeSelection $typeSelection): RedirectResponse
    {
        $data = $this->validatedAttraction($request, $attraction);
        $photoData = $photos->validate($request, $attraction);
        try {
            $removedPaths = DB::transaction(function () use ($attraction, $data, $request, $photos, $photoData, $typeSelection): array {
                $locked = Attraction::query()->whereKey($attraction->id)->lockForUpdate()->firstOrFail();
                abort_unless($locked->version === $request->integer('version'), 409, 'This attraction has changed. Reload it before editing.');
                $data['attributes']['types'] = $typeSelection->types($data['attributes']['types'] ?? [], $data['new_attraction_type_name']);
                $locked->fill($data['attributes']);
                $locked->forceFill(['version' => $locked->version + 1])->save();
                $locked->villages()->sync($data['village_ids']);
                $locked->villagers()->sync($data['villager_ids']);
                $removedPaths = $photos->updateExisting($locked->load('photos'), $photoData);
                $photos->save($locked, $photoData);
                $locked->forceFill(['photo_collected_status' => $locked->photos()->exists() ? 1 : 0])->save();
                Log::info('Attraction updated by admin.', ['attraction_id' => $locked->id, 'admin_id' => $request->attributes->get('admin_identity')['user']->id, 'status' => $locked->status, 'version' => $locked->version]);

                return $removedPaths;
            }, 3);
        } catch (\Throwable $exception) {
            $photos->cleanup();
            throw $exception;
        }
        Storage::disk('local')->delete($removedPaths);

        return redirect()->route('admin.attractions.show', $attraction)->with('status', 'Attraction updated. Approval status is unchanged.');
    }

    public function approve(Request $request, Attraction $attraction): RedirectResponse
    {
        return $this->transition($request, $attraction, ['pending', 'deapproved'], 'approved');
    }

    public function deapprove(Request $request, Attraction $attraction): RedirectResponse
    {
        return $this->transition($request, $attraction, ['approved'], 'deapproved');
    }

    public function deactivate(Request $request, Attraction $attraction): RedirectResponse
    {
        return $this->transition($request, $attraction, ['pending', 'approved', 'deapproved'], 'deactivated');
    }

    public function reactivate(Request $request, Attraction $attraction): RedirectResponse
    {
        return $this->transition($request, $attraction, ['deactivated'], 'approved')->with('status', 'Attraction reactivated.');
    }

    /** @return array<string, mixed> */
    private function formData(Request $request): array
    {
        return [
            'states' => State::query()->where('status', 'active')->orderBy('name')->get(['id', 'name']),
            'districts' => District::query()->where('status', 'active')->orderBy('name')->get(['id', 'state_id', 'name']),
            'villages' => Village::query()->active()->whereNotNull('state_id')->whereNotNull('district_id')->orderBy('name')->get(['id', 'name', 'district_id']),
            'villagers' => app(AdminVillagerAssignments::class)->options(),
            'types' => AttractionType::query()->where('status', 'active')->orderBy('name')->get(['name'])->map(fn (AttractionType $type): object => (object) ['id' => $type->name, 'name' => $type->name]),
            'admin' => $request->attributes->get('admin_identity')['user'],
        ];
    }

    /** @return array{attributes: array<string, mixed>, village_ids: array<int, int|string>, new_attraction_type_name: ?string} */
    private function validatedAttraction(Request $request, ?Attraction $attraction = null): array
    {
        return app(AdminContentForms::class)->attraction($request, $attraction);
    }

    /** @param list<string> $from */
    private function transition(Request $request, Attraction $attraction, array $from, string $to): RedirectResponse
    {
        abort_if(array_diff(array_keys($request->except('_token')), ['version']) !== [], 422);
        $request->validate(['version' => ['required', 'integer', 'min:1']]);
        $this->changeStatus($request->attributes->get('admin_identity')['user'], $attraction, $from, $to, $request->integer('version'));

        return redirect()->route('admin.attractions.show', $attraction)->with('status', 'Attraction '.($to === 'deapproved' ? 'disapproved' : $to).'.');
    }

    /** @param list<string> $from */
    private function changeStatus(User $admin, Attraction $attraction, array $from, string $to, int $expectedVersion): void
    {
        DB::transaction(function () use ($admin, $attraction, $from, $to, $expectedVersion): void {
            $locked = Attraction::query()->whereKey($attraction->id)->lockForUpdate()->firstOrFail();
            abort_unless($locked->version === $expectedVersion && in_array($locked->status, $from, true), 409, 'This attraction has changed. Reload it before continuing.');
            if ($to === 'approved') {
                app(ContentOwnership::class)->assertPublishable($locked);
                $villages = $locked->villages()->lockForUpdate()->get();
                abort_unless($villages->isNotEmpty() && $villages->every(fn (Village $village): bool => $village->status === 'active'), 409, 'A selected village is inactive.');
                $location = $villages->first();
                abort_unless($location->state_id && $location->district_id
                    && $villages->every(fn (Village $village): bool => $village->state_id === $location->state_id && $village->district_id === $location->district_id), 409, 'Selected villages must share an active district.');
                abort_unless(State::query()->whereKey($location->state_id)->where('status', 'active')->lockForUpdate()->first(), 409, 'The selected state is inactive.');
                abort_unless(District::query()->whereKey($location->district_id)->where('state_id', $location->state_id)->where('status', 'active')->lockForUpdate()->first(), 409, 'The selected district is inactive.');
                $types = $locked->listingTypes()->lockForUpdate()->get();
                abort_unless($types->every(fn (AttractionType $type): bool => $type->status === 'active'), 409, 'A selected attraction type is inactive.');
            }
            DB::table('attraction_reviews')->insert([
                'attraction_id' => $locked->id,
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
            Log::info('Attraction status changed.', ['attraction_id' => $locked->id, 'status' => $to, 'admin_id' => $admin->id, 'version' => $locked->version]);
        }, 3);
    }
}
