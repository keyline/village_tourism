<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Attraction;
use App\Models\AttractionType;
use App\Models\District;
use App\Models\State;
use App\Models\Village;
use App\Rules\YouTubeVideoUrl;
use App\Services\AdminContentPhotos;
use App\Services\AdminVillagerAssignments;
use App\Services\AttractionTypeSelection;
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
        ]);

        return view('admin.attractions.index', [
            'attractions' => Attraction::query()->with(['villages:id,name,district,state', 'photos'])
                ->when($filters['search'] ?? null, fn ($query, $search) => $query->where('name', 'like', '%'.$search.'%'))
                ->when($filters['status'] ?? null, fn ($query, $status) => $query->where('status', $status))
                ->latest('id')->paginate(15)->withQueryString(),
            'filters' => $filters,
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
                Log::info('Attraction added for review.', ['attraction_id' => $attraction->id, 'admin_id' => $attraction->created_by]);

                return $attraction;
            }, 3);
        } catch (\Throwable $exception) {
            $photos->cleanup();
            throw $exception;
        }

        return redirect()->route('admin.attractions.show', $attraction)->with('status', 'Attraction added for review.');
    }

    public function show(Request $request, Attraction $attraction): View
    {
        return view('admin.attractions.show', [
            'attraction' => $attraction->load(['villages', 'villagers.user', 'reviewer']),
            'reviews' => DB::table('attraction_reviews')->where('attraction_id', $attraction->id)->orderByDesc('version')->get(),
            'admin' => $request->attributes->get('admin_identity')['user'],
        ]);
    }

    public function edit(Request $request, Attraction $attraction): View
    {
        abort_if($attraction->status === 'deactivated', 409);

        return view('admin.attractions.form', [...$this->formData($request), 'attraction' => $attraction->load(['villages', 'villagers', 'photos'])]);
    }

    public function update(Request $request, Attraction $attraction, AdminContentPhotos $photos, AttractionTypeSelection $typeSelection): RedirectResponse
    {
        $data = $this->validatedAttraction($request, $attraction);
        $photoData = $photos->validate($request, $attraction);
        try {
            $removedPaths = DB::transaction(function () use ($attraction, $data, $request, $photos, $photoData, $typeSelection): array {
                $locked = Attraction::query()->whereKey($attraction->id)->lockForUpdate()->firstOrFail();
                abort_unless($locked->version === $request->integer('version') && $locked->status !== 'deactivated', 409, 'This attraction has changed. Reload it before editing.');
                $data['attributes']['types'] = $typeSelection->types($data['attributes']['types'] ?? [], $data['new_attraction_type_name']);
                $locked->fill($data['attributes']);
                $locked->forceFill(['status' => 'pending', 'reviewed_by' => null, 'reviewed_at' => null, 'version' => $locked->version + 1])->save();
                $locked->villages()->sync($data['village_ids']);
                $locked->villagers()->sync($data['villager_ids']);
                $removedPaths = $photos->updateExisting($locked->load('photos'), $photoData);
                $photos->save($locked, $photoData);
                $locked->forceFill(['photo_collected_status' => $locked->photos()->exists() ? 1 : 0])->save();
                Log::info('Attraction updated for review.', ['attraction_id' => $locked->id, 'admin_id' => $request->attributes->get('admin_identity')['user']->id, 'version' => $locked->version]);

                return $removedPaths;
            }, 3);
        } catch (\Throwable $exception) {
            $photos->cleanup();
            throw $exception;
        }
        Storage::disk('local')->delete($removedPaths);

        return redirect()->route('admin.attractions.show', $attraction)->with('status', 'Attraction updated and sent for review.');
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
        abort_if(array_diff(array_keys($request->except('_token', '_method')), ['name', 'short_description', 'description', 'state_id', 'district_id', 'village_ids', 'villager_ids', 'types', 'new_attraction_type_name', 'version', 'youtube_video_url', 'photos', 'remove_photo_ids', 'existing_photo_descriptions']) !== [], 422);
        $data = $request->validate([
            'youtube_video_url' => ['nullable', 'url', 'max:2048', new YouTubeVideoUrl],
            'name' => ['required', 'string', 'max:150'],
            'short_description' => ['required', 'string', 'max:500'],
            'description' => ['required', 'string', 'max:10000'],
            'state_id' => ['required', 'integer', Rule::exists('states', 'id')->where('status', 'active')],
            'district_id' => ['required', 'integer', Rule::exists('districts', 'id')->where('state_id', $request->input('state_id'))->where('status', 'active')],
            'village_ids' => ['required', 'array', 'list', 'min:1'],
            'village_ids.*' => ['required', 'integer', 'distinct', Rule::exists('villages', 'id')->where('state_id', $request->input('state_id'))->where('district_id', $request->input('district_id'))->where('status', 'active')],
            'types' => [Rule::requiredIf(! $request->filled('new_attraction_type_name')), 'array', 'list'],
            'types.*' => ['required', 'string', 'distinct', Rule::exists('attraction_types', 'name')->where('status', 'active')],
            'new_attraction_type_name' => ['nullable', 'string', 'min:2', 'max:100', 'not_regex:/[<>\pC]/u'],
            'version' => [$attraction ? 'required' : 'prohibited', 'integer', 'min:1'],
        ]);

        return [
            'attributes' => collect($data)->only(['name', 'short_description', 'description', 'types', 'youtube_video_url'])->all(),
            'village_ids' => $data['village_ids'],
            'villager_ids' => app(AdminVillagerAssignments::class)->validatedIds($request, $data['village_ids']),
            'new_attraction_type_name' => $data['new_attraction_type_name'] ?? null,
        ];
    }

    /** @param list<string> $from */
    private function transition(Request $request, Attraction $attraction, array $from, string $to): RedirectResponse
    {
        abort_if(array_diff(array_keys($request->except('_token')), ['version']) !== [], 422);
        $request->validate(['version' => ['required', 'integer', 'min:1']]);
        DB::transaction(function () use ($request, $attraction, $from, $to): void {
            $locked = Attraction::query()->whereKey($attraction->id)->lockForUpdate()->firstOrFail();
            abort_unless($locked->version === $request->integer('version') && in_array($locked->status, $from, true), 409, 'This attraction has changed. Reload it before continuing.');
            if ($to === 'approved') {
                $villages = $locked->villages()->lockForUpdate()->get();
                abort_unless($villages->isNotEmpty() && $villages->every(fn (Village $village): bool => $village->status === 'active'), 409, 'A selected village is inactive.');
                $location = $villages->first();
                abort_unless($location->state_id && $location->district_id
                    && $villages->every(fn (Village $village): bool => $village->state_id === $location->state_id && $village->district_id === $location->district_id), 409, 'Selected villages must share an active district.');
                abort_unless(State::query()->whereKey($location->state_id)->where('status', 'active')->lockForUpdate()->first(), 409, 'The selected state is inactive.');
                abort_unless(District::query()->whereKey($location->district_id)->where('state_id', $location->state_id)->where('status', 'active')->lockForUpdate()->first(), 409, 'The selected district is inactive.');
                abort_unless(AttractionType::query()->where('status', 'active')->whereIn('name', $locked->types)->count() === count($locked->types), 409, 'A selected attraction type is inactive.');
            }
            DB::table('attraction_reviews')->insert([
                'attraction_id' => $locked->id,
                'version' => $locked->version,
                'decision' => $to,
                'reviewed_by' => $request->attributes->get('admin_identity')['user']->id,
                'created_at' => now(),
            ]);
            $locked->forceFill([
                'status' => $to,
                'version' => $locked->version + 1,
                'reviewed_by' => $to === 'deactivated' ? $locked->reviewed_by : $request->attributes->get('admin_identity')['user']->id,
                'reviewed_at' => $to === 'deactivated' ? $locked->reviewed_at : now(),
                'deactivated_by' => $to === 'deactivated' ? $request->attributes->get('admin_identity')['user']->id : null,
                'deactivated_at' => $to === 'deactivated' ? now() : null,
            ])->save();
            Log::info('Attraction status changed.', ['attraction_id' => $locked->id, 'status' => $to, 'admin_id' => $request->attributes->get('admin_identity')['user']->id, 'version' => $locked->version]);
        }, 3);

        return redirect()->route('admin.attractions.show', $attraction)->with('status', 'Attraction '.$to.'.');
    }
}
