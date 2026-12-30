<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Category;
use App\Models\Community;
use App\Models\District;
use App\Models\State;
use App\Models\Tour;
use App\Models\TourType;
use App\Models\User;
use App\Models\Village;
use App\Services\AdminContentForms;
use App\Services\AdminContentPhotos;
use App\Services\AdminVillagerAssignments;
use App\Services\ContentOwnership;
use App\Services\TourMasterSelections;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\Rule;
use Illuminate\View\View;

class TourController extends Controller
{
    public function index(Request $request): View
    {
        $filters = $request->validate([
            'search' => ['nullable', 'string', 'max:100'],
            'status' => ['nullable', Rule::in(['pending', 'approved', 'deapproved', 'deactivated'])],
            'state_id' => ['nullable', 'integer', Rule::exists('states', 'id')],
        ]);

        return view('admin.tours.index', [
            'tours' => Tour::query()->with(['villages:id,name', 'communities:id,name', 'photos'])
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
        return view('admin.tours.form', $this->formData($request));
    }

    public function store(Request $request, AdminContentPhotos $photos, TourMasterSelections $selections): RedirectResponse
    {
        $data = $this->validatedTour($request);
        $photoData = $photos->validate($request);
        try {
            $tour = DB::transaction(function () use ($data, $request, $photos, $photoData, $selections): Tour {
                $communityIds = $selections->communities($data['community_ids'], $data['new_community_name']);
                $data['attributes']['types'] = $selections->types($data['attributes']['types'] ?? [], $data['new_tour_type_name']);
                $tour = new Tour;
                $tour->fill($data['attributes']);
                $tour->forceFill(['created_by' => $request->attributes->get('admin_identity')['user']->id])->save();
                $tour->villages()->sync($data['village_ids']);
                $tour->villagers()->sync($data['villager_ids']);
                $tour->communities()->sync($communityIds);
                $photos->save($tour, $photoData);
                $tour->refresh();
                $this->changeStatus($request->attributes->get('admin_identity')['user'], $tour, ['pending'], 'approved', $tour->version);
                Log::info('Tour added and approved.', ['tour_id' => $tour->id, 'admin_id' => $tour->created_by]);

                return $tour;
            }, 3);
        } catch (\Throwable $exception) {
            $photos->cleanup();
            throw $exception;
        }

        return redirect()->route('admin.tours.show', $tour)->with('status', 'Tour added and approved.');
    }

    public function show(Request $request, Tour $tour): View
    {
        return view('admin.tours.show', [
            'tour' => $tour->load(['villages', 'communities', 'villagers.user', 'reviewer', 'photos']),
            'reviews' => DB::table('tour_reviews')->where('tour_id', $tour->id)->orderByDesc('version')->get(),
            'admin' => $request->attributes->get('admin_identity')['user'],
        ]);
    }

    public function edit(Request $request, Tour $tour): View
    {
        return view('admin.tours.form', [...$this->formData($request), 'tour' => $tour->load(['villages', 'villagers', 'communities', 'photos'])]);
    }

    public function update(Request $request, Tour $tour, AdminContentPhotos $photos, TourMasterSelections $selections): RedirectResponse
    {
        $data = $this->validatedTour($request, $tour);
        $photoData = $photos->validate($request, $tour);
        try {
            $removedPaths = DB::transaction(function () use ($tour, $data, $request, $photos, $photoData, $selections): array {
                $locked = Tour::query()->whereKey($tour->id)->lockForUpdate()->firstOrFail();
                abort_unless($locked->version === $request->integer('version'), 409, 'This tour has changed. Reload it before editing.');
                $communityIds = $selections->communities($data['community_ids'], $data['new_community_name']);
                $data['attributes']['types'] = $selections->types($data['attributes']['types'] ?? [], $data['new_tour_type_name']);
                $locked->fill($data['attributes']);
                $locked->forceFill(['version' => $locked->version + 1])->save();
                $locked->villages()->sync($data['village_ids']);
                $locked->villagers()->sync($data['villager_ids']);
                $locked->communities()->sync($communityIds);
                $removedPaths = $photos->updateExisting($locked->load('photos'), $photoData);
                $photos->save($locked, $photoData);
                Log::info('Tour updated by admin.', ['tour_id' => $locked->id, 'admin_id' => $request->attributes->get('admin_identity')['user']->id, 'status' => $locked->status, 'version' => $locked->version]);

                return $removedPaths;
            }, 3);
        } catch (\Throwable $exception) {
            $photos->cleanup();
            throw $exception;
        }
        Storage::disk('local')->delete($removedPaths);

        return redirect()->route('admin.tours.show', $tour)->with('status', 'Tour updated. Approval status is unchanged.');
    }

    public function approve(Request $request, Tour $tour): RedirectResponse
    {
        return $this->transition($request, $tour, ['pending', 'deapproved'], 'approved');
    }

    public function deapprove(Request $request, Tour $tour): RedirectResponse
    {
        return $this->transition($request, $tour, ['approved'], 'deapproved');
    }

    public function deactivate(Request $request, Tour $tour): RedirectResponse
    {
        return $this->transition($request, $tour, ['pending', 'approved', 'deapproved'], 'deactivated');
    }

    public function reactivate(Request $request, Tour $tour): RedirectResponse
    {
        return $this->transition($request, $tour, ['deactivated'], 'approved')->with('status', 'Tour reactivated.');
    }

    /** @return array<string, mixed> */
    private function formData(Request $request): array
    {
        return [
            'states' => State::query()->where('status', 'active')->orderBy('name')->get(['id', 'name']),
            'districts' => District::query()->where('status', 'active')->orderBy('name')->get(['id', 'state_id', 'name']),
            'villages' => Village::query()->active()->whereNotNull('state_id')->whereNotNull('district_id')->orderBy('name')->get(['id', 'name', 'state_id', 'district_id', 'latitude', 'longitude']),
            'villagers' => app(AdminVillagerAssignments::class)->options(),
            'communities' => Community::query()->where('status', 'active')->orderBy('name')->get(),
            'types' => TourType::query()->where('status', 'active')->orderBy('name')->get(['name'])->map(fn (TourType $type): object => (object) ['id' => $type->name, 'name' => $type->name]),
            'admin' => $request->attributes->get('admin_identity')['user'],
        ];
    }

    /** @return array{attributes: array<string, mixed>, village_ids: array<int, int|string>, community_ids: array<int, int|string>, new_community_name: ?string, new_tour_type_name: ?string} */
    private function validatedTour(Request $request, ?Tour $tour = null): array
    {
        return app(AdminContentForms::class)->tour($request, $tour);
    }

    /** @param list<string> $from */
    private function transition(Request $request, Tour $tour, array $from, string $to): RedirectResponse
    {
        abort_if(array_diff(array_keys($request->except('_token')), ['version']) !== [], 422);
        $request->validate(['version' => ['required', 'integer', 'min:1']]);
        $this->changeStatus($request->attributes->get('admin_identity')['user'], $tour, $from, $to, $request->integer('version'));

        return redirect()->route('admin.tours.show', $tour)->with('status', 'Tour '.($to === 'deapproved' ? 'disapproved' : $to).'.');
    }

    /** @param list<string> $from */
    private function changeStatus(User $admin, Tour $tour, array $from, string $to, int $expectedVersion): void
    {
        DB::transaction(function () use ($admin, $tour, $from, $to, $expectedVersion): void {
            $locked = Tour::query()->whereKey($tour->id)->lockForUpdate()->firstOrFail();
            abort_unless($locked->version === $expectedVersion && in_array($locked->status, $from, true), 409, 'This tour has changed. Reload it before continuing.');
            if ($to === 'approved') {
                app(ContentOwnership::class)->assertPublishable($locked);
                abort_unless(Category::query()->active()->whereKey($locked->category_id)->lockForUpdate()->first(), 409, 'The listing category is inactive.');
                $villages = $locked->villages()->lockForUpdate()->get();
                abort_if($villages->isEmpty(), 409, 'Select at least one village before approving this tour.');
                abort_unless($villages->every(fn (Village $village): bool => $village->status === 'active'), 409, 'A selected village is inactive.');
                $location = $villages->first();
                abort_unless($location->state_id && $location->district_id
                    && $villages->every(fn (Village $village): bool => $village->state_id === $location->state_id && $village->district_id === $location->district_id), 409, 'Selected villages must share an active district.');
                abort_unless(State::query()->whereKey($location->state_id)->where('status', 'active')->lockForUpdate()->first(), 409, 'The selected state is inactive.');
                abort_unless(District::query()->whereKey($location->district_id)->where('state_id', $location->state_id)->where('status', 'active')->lockForUpdate()->first(), 409, 'The selected district is inactive.');
                $communities = $locked->communities()->lockForUpdate()->get();
                abort_unless($communities->every(fn (Community $community): bool => $community->status === 'active'), 409, 'A selected community is inactive.');
                $types = $locked->listingTypes()->lockForUpdate()->get();
                abort_unless($types->every(fn (TourType $type): bool => $type->status === 'active'), 409, 'A selected tour type is inactive.');
            }
            DB::table('tour_reviews')->insert([
                'tour_id' => $locked->id,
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
            Log::info('Tour status changed.', ['tour_id' => $locked->id, 'status' => $to, 'admin_id' => $admin->id, 'version' => $locked->version]);
        }, 3);
    }
}
