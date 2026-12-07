<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Category;
use App\Models\District;
use App\Models\LocalBusiness;
use App\Models\OfferingType;
use App\Models\ProductCategory;
use App\Models\State;
use App\Models\Village;
use App\Rules\YouTubeVideoUrl;
use App\Services\AdminContentPhotos;
use App\Services\AdminVillagerAssignments;
use App\Services\LocalBusinessDescription;
use App\Services\OfferingTypeSelection;
use App\Services\ProductCategorySelection;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;
use Illuminate\View\View;

class LocalBusinessController extends Controller
{
    public function index(Request $request): View
    {
        $filters = $request->validate([
            'search' => ['nullable', 'string', 'max:100'],
            'status' => ['nullable', Rule::in(['pending', 'approved', 'deapproved', 'deactivated'])],
        ]);

        return view('admin.local-businesses.index', [
            'localBusinesses' => LocalBusiness::query()->with(['category:id,name', 'offeringTypes:id,name', 'productCategories:id,name', 'villages:id,name,district,state', 'photos'])
                ->when($filters['search'] ?? null, fn ($query, $search) => $query->where('name', 'like', '%'.$search.'%'))
                ->when($filters['status'] ?? null, fn ($query, $status) => $query->where('status', $status))
                ->latest('id')->paginate(15)->withQueryString(),
            'filters' => $filters,
            'admin' => $request->attributes->get('admin_identity')['user'],
        ]);
    }

    public function create(Request $request): View
    {
        return view('admin.local-businesses.form', $this->formData($request));
    }

    public function store(Request $request, AdminContentPhotos $photos, LocalBusinessDescription $descriptions, OfferingTypeSelection $offeringTypes, ProductCategorySelection $productCategories): RedirectResponse
    {
        $data = $this->validatedLocalBusiness($request, $descriptions);
        $photoData = $photos->validate($request);
        try {
            $localBusiness = DB::transaction(function () use ($data, $request, $photos, $photoData, $offeringTypes, $productCategories): LocalBusiness {
                $localBusiness = new LocalBusiness;
                $localBusiness->fill($data['attributes']);
                $localBusiness->forceFill(['created_by' => $request->attributes->get('admin_identity')['user']->id])->save();
                $localBusiness->offeringTypes()->sync($offeringTypes->ids($data['offering_type_ids'], $data['new_offering_type_name']));
                $localBusiness->villages()->sync($data['village_ids']);
                $localBusiness->villagers()->sync($data['villager_ids']);
                $localBusiness->productCategories()->sync($productCategories->ids($data['product_category_ids'], $data['new_product_category_name']));
                $photos->save($localBusiness, $photoData);
                Log::info('Local business added for review.', ['local_business_id' => $localBusiness->id, 'admin_id' => $localBusiness->created_by]);

                return $localBusiness;
            }, 3);
        } catch (\Throwable $exception) {
            $photos->cleanup();
            throw $exception;
        }

        return redirect()->route('admin.local-businesses.show', $localBusiness)->with('status', 'Local business added for review.');
    }

    public function show(Request $request, LocalBusiness $localBusiness, LocalBusinessDescription $descriptions): View
    {
        return view('admin.local-businesses.show', [
            'localBusiness' => $localBusiness->load(['category', 'offeringTypes', 'productCategories', 'villages', 'villagers.user', 'reviewer']),
            'descriptionHtml' => $descriptions->sanitize($localBusiness->description),
            'reviews' => DB::table('local_business_reviews')->where('local_business_id', $localBusiness->id)->orderByDesc('version')->get(),
            'admin' => $request->attributes->get('admin_identity')['user'],
        ]);
    }

    public function edit(Request $request, LocalBusiness $localBusiness): View
    {
        abort_if($localBusiness->status === 'deactivated', 409);

        return view('admin.local-businesses.form', [...$this->formData($request), 'localBusiness' => $localBusiness->load(['villages', 'villagers', 'offeringTypes', 'productCategories', 'photos'])]);
    }

    public function update(Request $request, LocalBusiness $localBusiness, AdminContentPhotos $photos, LocalBusinessDescription $descriptions, OfferingTypeSelection $offeringTypes, ProductCategorySelection $productCategories): RedirectResponse
    {
        $data = $this->validatedLocalBusiness($request, $descriptions, $localBusiness);
        $photoData = $photos->validate($request, $localBusiness);
        try {
            $removedPaths = DB::transaction(function () use ($localBusiness, $data, $request, $photos, $photoData, $offeringTypes, $productCategories): array {
                $locked = LocalBusiness::query()->whereKey($localBusiness->id)->lockForUpdate()->firstOrFail();
                abort_unless($locked->version === $request->integer('version') && $locked->status !== 'deactivated', 409, 'This local business has changed. Reload it before editing.');
                $locked->fill($data['attributes']);
                $locked->forceFill(['status' => 'pending', 'reviewed_by' => null, 'reviewed_at' => null, 'version' => $locked->version + 1])->save();
                $locked->offeringTypes()->sync($offeringTypes->ids($data['offering_type_ids'], $data['new_offering_type_name']));
                $locked->villages()->sync($data['village_ids']);
                $locked->villagers()->sync($data['villager_ids']);
                $locked->productCategories()->sync($productCategories->ids($data['product_category_ids'], $data['new_product_category_name']));
                $removedPaths = $photos->updateExisting($locked->load('photos'), $photoData);
                $photos->save($locked, $photoData);
                Log::info('Local business updated for review.', ['local_business_id' => $locked->id, 'admin_id' => $request->attributes->get('admin_identity')['user']->id, 'version' => $locked->version]);

                return $removedPaths;
            }, 3);
        } catch (\Throwable $exception) {
            $photos->cleanup();
            throw $exception;
        }
        Storage::disk('local')->delete($removedPaths);

        return redirect()->route('admin.local-businesses.show', $localBusiness)->with('status', 'Local business updated and sent for review.');
    }

    public function approve(Request $request, LocalBusiness $localBusiness): RedirectResponse
    {
        return $this->transition($request, $localBusiness, ['pending', 'deapproved'], 'approved');
    }

    public function deapprove(Request $request, LocalBusiness $localBusiness): RedirectResponse
    {
        return $this->transition($request, $localBusiness, ['approved'], 'deapproved');
    }

    public function deactivate(Request $request, LocalBusiness $localBusiness): RedirectResponse
    {
        return $this->transition($request, $localBusiness, ['pending', 'approved', 'deapproved'], 'deactivated');
    }

    /** @return array<string, mixed> */
    private function formData(Request $request): array
    {
        return [
            'categories' => Category::query()->active()->whereIn('name', Category::LISTING_NAMES)->orderBy('name')->get(),
            'defaultCategoryId' => Category::query()->active()->where('name', 'Product')->value('id'),
            'states' => State::query()->where('status', 'active')->orderBy('name')->get(['id', 'name']),
            'districts' => District::query()->where('status', 'active')->orderBy('name')->get(['id', 'state_id', 'name']),
            'villages' => Village::query()->active()->whereNotNull('state_id')->whereNotNull('district_id')->orderBy('name')->get(['id', 'name', 'district_id']),
            'villagers' => app(AdminVillagerAssignments::class)->options(),
            'offeringTypes' => OfferingType::query()->where('status', 'active')->orderBy('name')->get(['id', 'name']),
            'productCategories' => ProductCategory::query()->where('status', 'active')->orderBy('name')->get(['id', 'name']),
            'admin' => $request->attributes->get('admin_identity')['user'],
        ];
    }

    /** @return array{attributes: array<string, mixed>, village_ids: array<int, int|string>, villager_ids: array<int, int|string>, offering_type_ids: array<int, int|string>, new_offering_type_name: ?string, product_category_ids: array<int, int|string>, new_product_category_name: ?string} */
    private function validatedLocalBusiness(Request $request, LocalBusinessDescription $descriptions, ?LocalBusiness $localBusiness = null): array
    {
        abort_if(array_diff(array_keys($request->except('_token', '_method')), ['name', 'description', 'contact_person', 'contact_number', 'website', 'category_id', 'offering_type_ids', 'new_offering_type_name', 'product_category_ids', 'new_product_category_name', 'state_id', 'district_id', 'village_ids', 'villager_ids', 'version', 'youtube_video_url', 'photos', 'remove_photo_ids', 'existing_photo_descriptions']) !== [], 422);
        $website = trim((string) $request->input('website', ''));
        if ($website !== '' && preg_match('/^[a-z0-9-]+(?:\.[a-z0-9-]+)+(?:\:[0-9]+)?(?:[\/?#].*)?$/i', $website)) {
            $request->merge(['website' => 'https://'.$website]);
        }
        $data = $request->validate([
            'youtube_video_url' => ['nullable', 'url', 'max:2048', new YouTubeVideoUrl],
            'name' => ['required', 'string', 'max:150'],
            'description' => ['required', 'string', 'max:10000'],
            'contact_person' => ['required', 'string', 'max:150'],
            'contact_number' => ['required', 'string', 'max:30', 'regex:/^\+?[0-9][0-9() -]{5,29}$/'],
            'website' => ['nullable', 'url', 'starts_with:http://,https://', 'max:2048'],
            'category_id' => ['required', 'integer', Rule::exists('categories', 'id')->where('status', 'active')->whereIn('name', Category::LISTING_NAMES)],
            'offering_type_ids' => [Rule::requiredIf(! $request->filled('new_offering_type_name')), 'array', 'list'],
            'offering_type_ids.*' => ['required', 'integer', 'distinct', Rule::exists('offering_types', 'id')->where('status', 'active')],
            'new_offering_type_name' => ['nullable', 'string', 'min:2', 'max:100', 'not_regex:/[<>\pC]/u'],
            'product_category_ids' => [Rule::requiredIf(! $request->filled('new_product_category_name')), 'array', 'list'],
            'product_category_ids.*' => ['required', 'integer', 'distinct', Rule::exists('product_categories', 'id')->where('status', 'active')],
            'new_product_category_name' => ['nullable', 'string', 'min:2', 'max:100', 'not_regex:/[<>\pC]/u'],
            'state_id' => ['required', 'integer', Rule::exists('states', 'id')->where('status', 'active')],
            'district_id' => ['required', 'integer', Rule::exists('districts', 'id')->where('state_id', $request->input('state_id'))->where('status', 'active')],
            'village_ids' => ['required', 'array', 'list', 'min:1'],
            'village_ids.*' => ['required', 'integer', 'distinct', Rule::exists('villages', 'id')->where('state_id', $request->input('state_id'))->where('district_id', $request->input('district_id'))->where('status', 'active')],
            'version' => [$localBusiness ? 'required' : 'prohibited', 'integer', 'min:1'],
        ]);
        $description = $descriptions->sanitize($data['description']);
        if (preg_replace('/[\s\x{00A0}]+/u', '', html_entity_decode(strip_tags($description), ENT_QUOTES | ENT_HTML5, 'UTF-8')) === '') {
            throw ValidationException::withMessages(['description' => 'Enter a description with text.']);
        }
        $data['description'] = $description;

        return [
            'attributes' => collect($data)->only(['name', 'description', 'contact_person', 'contact_number', 'website', 'category_id', 'youtube_video_url'])->all(),
            'village_ids' => $data['village_ids'],
            'villager_ids' => app(AdminVillagerAssignments::class)->validatedIds($request, $data['village_ids']),
            'offering_type_ids' => $data['offering_type_ids'] ?? [],
            'new_offering_type_name' => $data['new_offering_type_name'] ?? null,
            'product_category_ids' => $data['product_category_ids'] ?? [],
            'new_product_category_name' => $data['new_product_category_name'] ?? null,
        ];
    }

    /** @param list<string> $from */
    private function transition(Request $request, LocalBusiness $localBusiness, array $from, string $to): RedirectResponse
    {
        abort_if(array_diff(array_keys($request->except('_token')), ['version']) !== [], 422);
        $request->validate(['version' => ['required', 'integer', 'min:1']]);
        DB::transaction(function () use ($request, $localBusiness, $from, $to): void {
            $locked = LocalBusiness::query()->whereKey($localBusiness->id)->lockForUpdate()->firstOrFail();
            abort_unless($locked->version === $request->integer('version') && in_array($locked->status, $from, true), 409, 'This local business has changed. Reload it before continuing.');
            if ($to === 'approved') {
                abort_unless(Category::query()->active()->whereKey($locked->category_id)->lockForUpdate()->first(), 409, 'The listing category is inactive.');
                $offeringTypes = $locked->offeringTypes()->lockForUpdate()->get();
                abort_unless($offeringTypes->isNotEmpty() && $offeringTypes->every(fn (OfferingType $type): bool => $type->status === 'active'), 409, 'A selected offering type is inactive.');
                $productCategories = $locked->productCategories()->lockForUpdate()->get();
                abort_unless($productCategories->isNotEmpty() && $productCategories->every(fn (ProductCategory $category): bool => $category->status === 'active'), 409, 'A selected product category is inactive.');
                $villages = $locked->villages()->lockForUpdate()->get();
                abort_unless($villages->isNotEmpty() && $villages->every(fn (Village $village): bool => $village->status === 'active'), 409, 'A selected village is inactive.');
                $location = $villages->first();
                abort_unless($location->state_id && $location->district_id
                    && $villages->every(fn (Village $village): bool => $village->state_id === $location->state_id && $village->district_id === $location->district_id), 409, 'Selected villages must share an active district.');
                abort_unless(State::query()->whereKey($location->state_id)->where('status', 'active')->lockForUpdate()->first(), 409, 'The selected state is inactive.');
                abort_unless(District::query()->whereKey($location->district_id)->where('state_id', $location->state_id)->where('status', 'active')->lockForUpdate()->first(), 409, 'The selected district is inactive.');
            }
            DB::table('local_business_reviews')->insert([
                'local_business_id' => $locked->id,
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
            Log::info('Local business status changed.', ['local_business_id' => $locked->id, 'status' => $to, 'admin_id' => $request->attributes->get('admin_identity')['user']->id, 'version' => $locked->version]);
        }, 3);

        return redirect()->route('admin.local-businesses.show', $localBusiness)->with('status', 'Local business '.($to === 'deapproved' ? 'deapproved' : $to).'.');
    }
}
