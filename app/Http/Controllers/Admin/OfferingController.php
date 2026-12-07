<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Category;
use App\Models\District;
use App\Models\Offering;
use App\Models\OfferingType;
use App\Models\State;
use App\Models\Village;
use App\Rules\YouTubeVideoUrl;
use App\Services\AdminContentPhotos;
use App\Services\AdminVillagerAssignments;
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
        ]);

        return view('admin.offerings.index', [
            'offerings' => Offering::query()->with(['category:id,name', 'offeringTypes:id,name', 'villages:id,name,district,state', 'photos'])
                ->when($filters['search'] ?? null, fn ($query, $search) => $query->where('name', 'like', '%'.$search.'%'))
                ->when($filters['status'] ?? null, fn ($query, $status) => $query->where('status', $status))
                ->latest('id')->paginate(15)->withQueryString(),
            'filters' => $filters,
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
                Log::info('Offering added for review.', ['offering_id' => $offering->id, 'admin_id' => $offering->created_by]);

                return $offering;
            }, 3);
        } catch (\Throwable $exception) {
            $photos->cleanup();
            throw $exception;
        }

        return redirect()->route('admin.offerings.show', $offering)->with('status', 'Offering added for review.');
    }

    public function show(Request $request, Offering $offering): View
    {
        return view('admin.offerings.show', [
            'offering' => $offering->load(['category', 'offeringTypes', 'villages', 'villagers.user', 'reviewer']),
            'reviews' => DB::table('offering_reviews')->where('offering_id', $offering->id)->orderByDesc('version')->get(),
            'admin' => $request->attributes->get('admin_identity')['user'],
        ]);
    }

    public function edit(Request $request, Offering $offering): View
    {
        abort_if($offering->status === 'deactivated', 409);

        return view('admin.offerings.form', [...$this->formData($request), 'offering' => $offering->load(['offeringTypes', 'villages', 'villagers', 'photos'])]);
    }

    public function update(Request $request, Offering $offering, AdminContentPhotos $photos, OfferingTypeSelection $typeSelection): RedirectResponse
    {
        $data = $this->validatedOffering($request, $offering);
        $photoData = $photos->validate($request, $offering);
        try {
            $removedPaths = DB::transaction(function () use ($offering, $data, $request, $photos, $photoData, $typeSelection): array {
                $locked = Offering::query()->whereKey($offering->id)->lockForUpdate()->firstOrFail();
                abort_unless($locked->version === $request->integer('version') && $locked->status !== 'deactivated', 409, 'This offering has changed. Reload it before editing.');
                $locked->fill($data['attributes']);
                $locked->forceFill(['status' => 'pending', 'reviewed_by' => null, 'reviewed_at' => null, 'version' => $locked->version + 1])->save();
                $locked->offeringTypes()->sync($typeSelection->ids($data['offering_type_ids'], $data['new_offering_type_name']));
                $locked->villages()->sync($data['village_ids']);
                $locked->villagers()->sync($data['villager_ids']);
                $removedPaths = $photos->updateExisting($locked->load('photos'), $photoData);
                $photos->save($locked, $photoData);
                Log::info('Offering updated for review.', ['offering_id' => $locked->id, 'admin_id' => $request->attributes->get('admin_identity')['user']->id, 'version' => $locked->version]);

                return $removedPaths;
            }, 3);
        } catch (\Throwable $exception) {
            $photos->cleanup();
            throw $exception;
        }
        Storage::disk('local')->delete($removedPaths);

        return redirect()->route('admin.offerings.show', $offering)->with('status', 'Offering updated and sent for review.');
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

    /** @return array<string, mixed> */
    private function formData(Request $request): array
    {
        return [
            'categories' => Category::query()->active()->whereIn('name', Category::LISTING_NAMES)->orderBy('name')->get(),
            'defaultCategoryId' => Category::query()->active()->where('name', 'Service')->value('id'),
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
        abort_if(array_diff(array_keys($request->except('_token', '_method')), ['name', 'description', 'location_text', 'link', 'category_id', 'offering_type_ids', 'new_offering_type_name', 'state_id', 'district_id', 'village_ids', 'villager_ids', 'version', 'youtube_video_url', 'photos', 'remove_photo_ids', 'existing_photo_descriptions']) !== [], 422);
        $data = $request->validate([
            'youtube_video_url' => ['nullable', 'url', 'max:2048', new YouTubeVideoUrl],
            'name' => ['required', 'string', 'max:150'],
            'description' => ['required', 'string', 'max:10000'],
            'location_text' => ['required', 'string', 'max:255'],
            'link' => ['nullable', 'url', 'starts_with:http://,https://', 'max:2048'],
            'category_id' => ['required', 'integer', Rule::exists('categories', 'id')->where('status', 'active')->whereIn('name', Category::LISTING_NAMES)],
            'offering_type_ids' => [Rule::requiredIf(! $request->filled('new_offering_type_name')), 'array', 'list'],
            'offering_type_ids.*' => ['required', 'integer', 'distinct', Rule::exists('offering_types', 'id')->where('status', 'active')],
            'new_offering_type_name' => ['nullable', 'string', 'min:2', 'max:100', 'not_regex:/[<>\pC]/u'],
            'state_id' => ['required', 'integer', Rule::exists('states', 'id')->where('status', 'active')],
            'district_id' => ['required', 'integer', Rule::exists('districts', 'id')->where('state_id', $request->input('state_id'))->where('status', 'active')],
            'village_ids' => ['required', 'array', 'list', 'min:1'],
            'village_ids.*' => ['required', 'integer', 'distinct', Rule::exists('villages', 'id')->where('state_id', $request->input('state_id'))->where('district_id', $request->input('district_id'))->where('status', 'active')],
            'version' => [$offering ? 'required' : 'prohibited', 'integer', 'min:1'],
        ]);

        return [
            'attributes' => collect($data)->only(['name', 'description', 'location_text', 'link', 'category_id', 'youtube_video_url'])->all(),
            'offering_type_ids' => $data['offering_type_ids'] ?? [],
            'new_offering_type_name' => $data['new_offering_type_name'] ?? null,
            'village_ids' => $data['village_ids'],
            'villager_ids' => app(AdminVillagerAssignments::class)->validatedIds($request, $data['village_ids']),
        ];
    }

    /** @param list<string> $from */
    private function transition(Request $request, Offering $offering, array $from, string $to): RedirectResponse
    {
        abort_if(array_diff(array_keys($request->except('_token')), ['version']) !== [], 422);
        $request->validate(['version' => ['required', 'integer', 'min:1']]);
        DB::transaction(function () use ($request, $offering, $from, $to): void {
            $locked = Offering::query()->whereKey($offering->id)->lockForUpdate()->firstOrFail();
            abort_unless($locked->version === $request->integer('version') && in_array($locked->status, $from, true), 409, 'This offering has changed. Reload it before continuing.');
            if ($to === 'approved') {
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
            Log::info('Offering status changed.', ['offering_id' => $locked->id, 'status' => $to, 'admin_id' => $request->attributes->get('admin_identity')['user']->id, 'version' => $locked->version]);
        }, 3);

        return redirect()->route('admin.offerings.show', $offering)->with('status', 'Offering '.($to === 'deapproved' ? 'deapproved' : $to).'.');
    }
}
