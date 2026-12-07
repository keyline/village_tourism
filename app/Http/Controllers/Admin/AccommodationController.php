<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Accommodation;
use App\Models\AccommodationType;
use App\Models\Category;
use App\Models\District;
use App\Models\State;
use App\Models\Taluka;
use App\Models\Village;
use App\Rules\YouTubeVideoUrl;
use App\Services\AdminContentPhotos;
use App\Services\AdminVillagerAssignments;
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
        ]);

        return view('admin.accommodations.index', [
            'accommodations' => Accommodation::query()->with(['category:id,name', 'accommodationType:id,name', 'taluka:id,name,state_id,district_id', 'taluka.district:id,name', 'taluka.state:id,name', 'contacts', 'photos'])
                ->when($filters['search'] ?? null, fn ($query, $search) => $query->where('name', 'like', '%'.$search.'%'))
                ->when($filters['status'] ?? null, fn ($query, $status) => $query->where('status', $status))
                ->latest('id')->paginate(15)->withQueryString(),
            'filters' => $filters,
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
                Log::info('Accommodation added for review.', ['accommodation_id' => $accommodation->id, 'admin_id' => $accommodation->created_by]);

                return $accommodation;
            }, 3);
        } catch (\Throwable $exception) {
            $photos->cleanup();
            throw $exception;
        }

        return redirect()->route('admin.accommodations.show', $accommodation)->with('status', 'Accommodation added for review.');
    }

    public function show(Request $request, Accommodation $accommodation): View
    {
        return view('admin.accommodations.show', [
            'accommodation' => $accommodation->load(['category', 'accommodationType', 'taluka.district', 'taluka.state', 'villages', 'contacts', 'villagers.user', 'reviewer']),
            'reviews' => DB::table('accommodation_reviews')->where('accommodation_id', $accommodation->id)->orderByDesc('version')->get(),
            'admin' => $request->attributes->get('admin_identity')['user'],
        ]);
    }

    public function edit(Request $request, Accommodation $accommodation): View
    {
        abort_if($accommodation->status === 'deactivated', 409);

        return view('admin.accommodations.form', [...$this->formData($request), 'accommodation' => $accommodation->load(['taluka', 'villages', 'villagers', 'contacts', 'photos'])]);
    }

    public function update(Request $request, Accommodation $accommodation, AdminContentPhotos $photos): RedirectResponse
    {
        $data = $this->validatedAccommodation($request, $accommodation);
        $photoData = $photos->validate($request, $accommodation);
        try {
            $removedPaths = DB::transaction(function () use ($accommodation, $data, $request, $photos, $photoData): array {
                $locked = Accommodation::query()->whereKey($accommodation->id)->lockForUpdate()->firstOrFail();
                abort_unless($locked->version === $request->integer('version') && $locked->status !== 'deactivated', 409, 'This accommodation has changed. Reload it before editing.');
                $locked->fill($data['attributes']);
                $locked->forceFill(['status' => 'pending', 'reviewed_by' => null, 'reviewed_at' => null, 'version' => $locked->version + 1])->save();
                $locked->contacts()->delete();
                $locked->contacts()->createMany(array_map(fn (string $number): array => ['number' => $number], $data['contact_numbers']));
                $locked->villages()->sync($data['village_ids']);
                $locked->villagers()->sync($data['villager_ids']);
                $removedPaths = $photos->updateExisting($locked->load('photos'), $photoData);
                $photos->save($locked, $photoData);
                Log::info('Accommodation updated for review.', ['accommodation_id' => $locked->id, 'admin_id' => $request->attributes->get('admin_identity')['user']->id, 'version' => $locked->version]);

                return $removedPaths;
            }, 3);
        } catch (\Throwable $exception) {
            $photos->cleanup();
            throw $exception;
        }
        Storage::disk('local')->delete($removedPaths);

        return redirect()->route('admin.accommodations.show', $accommodation)->with('status', 'Accommodation updated and sent for review.');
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

    /** @return array<string, mixed> */
    private function formData(Request $request): array
    {
        return [
            'categories' => Category::query()->active()->whereIn('name', Category::LISTING_NAMES)->orderBy('name')->get(),
            'defaultCategoryId' => Category::query()->active()->where('name', 'Accommodation')->value('id'),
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
        abort_if(array_diff(array_keys($request->except('_token', '_method')), ['name', 'category_id', 'accommodation_type_id', 'state_id', 'district_id', 'taluka_id', 'village_ids', 'villager_ids', 'contact_numbers', 'version', 'youtube_video_url', 'photos', 'remove_photo_ids', 'existing_photo_descriptions']) !== [], 422);
        $data = $request->validate([
            'youtube_video_url' => ['nullable', 'url', 'max:2048', new YouTubeVideoUrl],
            'name' => ['required', 'string', 'max:150'],
            'category_id' => ['required', 'integer', Rule::exists('categories', 'id')->where('status', 'active')->whereIn('name', Category::LISTING_NAMES)],
            'accommodation_type_id' => ['required', 'integer', Rule::exists('accommodation_types', 'id')->where('status', 'active')],
            'state_id' => ['required', 'integer', Rule::exists('states', 'id')->where('status', 'active')],
            'district_id' => ['required', 'integer', Rule::exists('districts', 'id')->where('state_id', $request->input('state_id'))->where('status', 'active')],
            'taluka_id' => ['required', 'integer', Rule::exists('talukas', 'id')->where('state_id', $request->input('state_id'))->where('district_id', $request->input('district_id'))->where('status', 'active')],
            'village_ids' => ['sometimes', 'array', 'list'],
            'village_ids.*' => ['required', 'integer', 'distinct', Rule::exists('villages', 'id')->where('state_id', $request->input('state_id'))->where('district_id', $request->input('district_id'))->where('status', 'active')],
            'contact_numbers' => ['sometimes', 'array', 'list', 'max:10'],
            'contact_numbers.*' => ['required', 'string', 'distinct', 'regex:/^\+?[0-9][0-9() -]{5,24}$/'],
            'version' => [$accommodation ? 'required' : 'prohibited', 'integer', 'min:1'],
        ]);

        return [
            'attributes' => collect($data)->only(['name', 'category_id', 'accommodation_type_id', 'taluka_id', 'youtube_video_url'])->all(),
            'contact_numbers' => $data['contact_numbers'] ?? [],
            'village_ids' => $data['village_ids'] ?? [],
            'villager_ids' => app(AdminVillagerAssignments::class)->validatedIds($request, $data['village_ids'] ?? []),
        ];
    }

    /** @param list<string> $from */
    private function transition(Request $request, Accommodation $accommodation, array $from, string $to): RedirectResponse
    {
        abort_if(array_diff(array_keys($request->except('_token')), ['version']) !== [], 422);
        $request->validate(['version' => ['required', 'integer', 'min:1']]);
        DB::transaction(function () use ($request, $accommodation, $from, $to): void {
            $locked = Accommodation::query()->whereKey($accommodation->id)->lockForUpdate()->firstOrFail();
            abort_unless($locked->version === $request->integer('version') && in_array($locked->status, $from, true), 409, 'This accommodation has changed. Reload it before continuing.');
            if ($to === 'approved') {
                abort_unless(Category::query()->active()->whereKey($locked->category_id)->lockForUpdate()->first(), 409, 'The listing category is inactive.');
                abort_unless(AccommodationType::query()->where('status', 'active')->whereKey($locked->accommodation_type_id)->lockForUpdate()->first(), 409, 'The accommodation type is inactive.');
                $taluka = Taluka::query()->where('status', 'active')->whereKey($locked->taluka_id)->lockForUpdate()->first();
                abort_unless($taluka, 409, 'The selected Taluka/Block is inactive.');
                abort_unless(District::query()->whereKey($taluka->district_id)->where('state_id', $taluka->state_id)->where('status', 'active')->lockForUpdate()->first(), 409, 'The selected district is inactive.');
                abort_unless(State::query()->whereKey($taluka->state_id)->where('status', 'active')->lockForUpdate()->first(), 409, 'The selected state is inactive.');
            }
            DB::table('accommodation_reviews')->insert([
                'accommodation_id' => $locked->id,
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
            Log::info('Accommodation status changed.', ['accommodation_id' => $locked->id, 'status' => $to, 'admin_id' => $request->attributes->get('admin_identity')['user']->id, 'version' => $locked->version]);
        }, 3);

        return redirect()->route('admin.accommodations.show', $accommodation)->with('status', 'Accommodation '.($to === 'deapproved' ? 'deapproved' : $to).'.');
    }
}
