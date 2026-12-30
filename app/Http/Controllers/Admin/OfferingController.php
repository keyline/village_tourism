<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Category;
use App\Models\District;
use App\Models\Offering;
use App\Models\OfferingType;
use App\Models\State;
use App\Models\User;
use App\Models\Village;
use App\Services\AdminContentForms;
use App\Services\AdminContentPhotos;
use App\Services\AdminVillagerAssignments;
use App\Services\ContentOwnership;
use App\Services\OfferingTypeSelection;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\Rule;
use Illuminate\View\View;

class OfferingController extends Controller
{
    public function index(Request $request): View
    {
        $filters = $request->validate([
            'search' => ['nullable', 'string', 'max:100'],
            'status' => ['nullable', Rule::in(['pending', 'approved', 'deapproved', 'deactivated'])],
            'state_id' => ['nullable', 'integer', Rule::exists('states', 'id')],
        ]);

        return view('admin.offerings.index', [
            'offerings' => Offering::query()->with(['offeringTypes:id,name', 'villages:id,name,district,state', 'photos'])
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
        return view('admin.offerings.form', $this->formData($request));
    }

    public function store(Request $request, AdminContentPhotos $photos, OfferingTypeSelection $typeSelection): RedirectResponse
    {
        $data = $this->validatedOffering($request);
        $photoData = $photos->validate($request);
        try {
            $offering = DB::transaction(function () use ($data, $request, $photos, $photoData, $typeSelection): Offering {
                $offering = new Offering;
                $offering->fill($data['attributes']);
                $offering->forceFill(['created_by' => $request->attributes->get('admin_identity')['user']->id])->save();
                $offering->offeringTypes()->sync($typeSelection->ids($data['offering_type_ids'], $data['new_offering_type_name']));
                $offering->villages()->sync($data['village_ids']);
                $offering->villagers()->sync($data['villager_ids']);
                $photos->save($offering, $photoData);
                $offering->refresh();
                $this->changeStatus($request->attributes->get('admin_identity')['user'], $offering, ['pending'], 'approved', $offering->version);
                Log::info('Offering added and approved.', ['offering_id' => $offering->id, 'admin_id' => $offering->created_by]);

                return $offering;
            }, 3);
        } catch (\Throwable $exception) {
            $photos->cleanup();
            throw $exception;
        }

        return redirect()->route('admin.offerings.show', $offering)->with('status', 'Offering added and approved.');
    }

    public function show(Request $request, Offering $offering): View
    {
        return view('admin.offerings.show', [
            'offering' => $offering->load(['offeringTypes', 'villages', 'villagers.user', 'reviewer', 'photos']),
            'reviews' => DB::table('offering_reviews')->where('offering_id', $offering->id)->orderByDesc('version')->get(),
            'admin' => $request->attributes->get('admin_identity')['user'],
        ]);
    }

    public function edit(Request $request, Offering $offering): View
    {
        return view('admin.offerings.form', [...$this->formData($request), 'offering' => $offering->load(['offeringTypes', 'villages', 'villagers', 'photos'])]);
    }

    public function update(Request $request, Offering $offering, AdminContentPhotos $photos, OfferingTypeSelection $typeSelection): RedirectResponse
    {
        $data = $this->validatedOffering($request, $offering);
        $photoData = $photos->validate($request, $offering);
        try {
            $removedPaths = DB::transaction(function () use ($offering, $data, $request, $photos, $photoData, $typeSelection): array {
                $locked = Offering::query()->whereKey($offering->id)->lockForUpdate()->firstOrFail();
                abort_unless($locked->version === $request->integer('version'), 409, 'This offering has changed. Reload it before editing.');
                $locked->fill($data['attributes']);
                $locked->forceFill(['version' => $locked->version + 1])->save();
                $locked->offeringTypes()->sync($typeSelection->ids($data['offering_type_ids'], $data['new_offering_type_name']));
                $locked->villages()->sync($data['village_ids']);
                $locked->villagers()->sync($data['villager_ids']);
                $removedPaths = $photos->updateExisting($locked->load('photos'), $photoData);
                $photos->save($locked, $photoData);
                Log::info('Offering updated by admin.', ['offering_id' => $locked->id, 'admin_id' => $request->attributes->get('admin_identity')['user']->id, 'status' => $locked->status, 'version' => $locked->version]);

                return $removedPaths;
            }, 3);
        } catch (\Throwable $exception) {
            $photos->cleanup();
            throw $exception;
        }
        Storage::disk('local')->delete($removedPaths);

        return redirect()->route('admin.offerings.show', $offering)->with('status', 'Offering updated. Approval status is unchanged.');
    }

    public function approve(Request $request, Offering $offering): RedirectResponse
    {
        return $this->transition($request, $offering, ['pending', 'deapproved'], 'approved');
    }

    public function deapprove(Request $request, Offering $offering): RedirectResponse
    {
        return $this->transition($request, $offering, ['approved'], 'deapproved');
    }

    public function deactivate(Request $request, Offering $offering): RedirectResponse
    {
        return $this->transition($request, $offering, ['pending', 'approved', 'deapproved'], 'deactivated');
    }

    public function reactivate(Request $request, Offering $offering): RedirectResponse
    {
        return $this->transition($request, $offering, ['deactivated'], 'approved')->with('status', 'Offering reactivated.');
    }

    /** @return array<string, mixed> */
    private function formData(Request $request): array
    {
        return [
            'states' => State::query()->where('status', 'active')->orderBy('name')->get(['id', 'name']),
            'districts' => District::query()->where('status', 'active')->orderBy('name')->get(['id', 'state_id', 'name']),
            'villages' => Village::query()->active()->whereNotNull('state_id')->whereNotNull('district_id')->orderBy('name')->get(['id', 'name', 'district_id']),
            'villagers' => app(AdminVillagerAssignments::class)->options(),
            'offeringTypes' => OfferingType::query()->where('status', 'active')->orderBy('name')->get(['id', 'name']),
            'admin' => $request->attributes->get('admin_identity')['user'],
        ];
    }

    /** @return array{attributes: array<string, mixed>, village_ids: array<int, int|string>, offering_type_ids: array<int, int|string>, new_offering_type_name: ?string, villager_ids: array<int, int|string>} */
    private function validatedOffering(Request $request, ?Offering $offering = null): array
    {
        return app(AdminContentForms::class)->offering($request, $offering);
    }

    /** @param list<string> $from */
    private function transition(Request $request, Offering $offering, array $from, string $to): RedirectResponse
    {
        abort_if(array_diff(array_keys($request->except('_token')), ['version']) !== [], 422);
        $request->validate(['version' => ['required', 'integer', 'min:1']]);
        $this->changeStatus($request->attributes->get('admin_identity')['user'], $offering, $from, $to, $request->integer('version'));

        return redirect()->route('admin.offerings.show', $offering)->with('status', 'Offering '.($to === 'deapproved' ? 'disapproved' : $to).'.');
    }

    /** @param list<string> $from */
    private function changeStatus(User $admin, Offering $offering, array $from, string $to, int $expectedVersion): void
    {
        DB::transaction(function () use ($admin, $offering, $from, $to, $expectedVersion): void {
            $locked = Offering::query()->whereKey($offering->id)->lockForUpdate()->firstOrFail();
            abort_unless($locked->version === $expectedVersion && in_array($locked->status, $from, true), 409, 'This offering has changed. Reload it before continuing.');
            if ($to === 'approved') {
                app(ContentOwnership::class)->assertPublishable($locked);
                abort_unless(Category::query()->active()->whereKey($locked->category_id)->lockForUpdate()->first(), 409, 'The listing category is inactive.');
                $types = $locked->offeringTypes()->lockForUpdate()->get();
                abort_unless($types->isNotEmpty() && $types->every(fn (OfferingType $type): bool => $type->status === 'active'), 409, 'A selected offering type is inactive.');
                $villages = $locked->villages()->lockForUpdate()->get();
                abort_unless($villages->isNotEmpty() && $villages->every(fn (Village $village): bool => $village->status === 'active'), 409, 'A selected village is inactive.');
                $location = $villages->first();
                abort_unless($location->state_id && $location->district_id
                    && $villages->every(fn (Village $village): bool => $village->state_id === $location->state_id && $village->district_id === $location->district_id), 409, 'Selected villages must share an active district.');
                abort_unless(State::query()->whereKey($location->state_id)->where('status', 'active')->lockForUpdate()->first(), 409, 'The selected state is inactive.');
                abort_unless(District::query()->whereKey($location->district_id)->where('state_id', $location->state_id)->where('status', 'active')->lockForUpdate()->first(), 409, 'The selected district is inactive.');
            }
            DB::table('offering_reviews')->insert([
                'offering_id' => $locked->id,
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
            Log::info('Offering status changed.', ['offering_id' => $locked->id, 'status' => $to, 'admin_id' => $admin->id, 'version' => $locked->version]);
        }, 3);
    }
}
