<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Category;
use App\Models\District;
use App\Models\LocalBusiness;
use App\Models\OfferingType;
use App\Models\ProductCategory;
use App\Models\State;
use App\Models\User;
use App\Models\Village;
use App\Services\AdminContentForms;
use App\Services\AdminContentPhotos;
use App\Services\AdminVillagerAssignments;
use App\Services\ContentOwnership;
use App\Services\ListingDescription;
use App\Services\OfferingTypeSelection;
use App\Services\ProductCategorySelection;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\Rule;
use Illuminate\View\View;

class LocalBusinessController extends Controller
{
    public function index(Request $request): View
    {
        $filters = $request->validate([
            'search' => ['nullable', 'string', 'max:100'],
            'status' => ['nullable', Rule::in(['pending', 'approved', 'deapproved', 'deactivated'])],
            'state_id' => ['nullable', 'integer', Rule::exists('states', 'id')],
        ]);

        return view('admin.local-businesses.index', [
            'localBusinesses' => LocalBusiness::query()->with(['offeringTypes:id,name', 'productCategories:id,name', 'villages:id,name,district,state', 'photos'])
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
        return view('admin.local-businesses.form', $this->formData($request));
    }

    public function store(Request $request, AdminContentPhotos $photos, ListingDescription $descriptions, OfferingTypeSelection $offeringTypes, ProductCategorySelection $productCategories): RedirectResponse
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
                $localBusiness->refresh();
                $this->changeStatus($request->attributes->get('admin_identity')['user'], $localBusiness, ['pending'], 'approved', $localBusiness->version);
                Log::info('Local business added and approved.', ['local_business_id' => $localBusiness->id, 'admin_id' => $localBusiness->created_by]);

                return $localBusiness;
            }, 3);
        } catch (\Throwable $exception) {
            $photos->cleanup();
            throw $exception;
        }

        return redirect()->route('admin.local-businesses.show', $localBusiness)->with('status', 'Local business added and approved.');
    }

    public function show(Request $request, LocalBusiness $localBusiness, ListingDescription $descriptions): View
    {
        return view('admin.local-businesses.show', [
            'localBusiness' => $localBusiness->load(['offeringTypes', 'productCategories', 'villages', 'villagers.user', 'reviewer', 'photos']),
            'descriptionHtml' => $descriptions->sanitize($localBusiness->description ?? ''),
            'reviews' => DB::table('local_business_reviews')->where('local_business_id', $localBusiness->id)->orderByDesc('version')->get(),
            'admin' => $request->attributes->get('admin_identity')['user'],
        ]);
    }

    public function edit(Request $request, LocalBusiness $localBusiness): View
    {
        return view('admin.local-businesses.form', [...$this->formData($request), 'localBusiness' => $localBusiness->load(['villages', 'villagers', 'offeringTypes', 'productCategories', 'photos'])]);
    }

    public function update(Request $request, LocalBusiness $localBusiness, AdminContentPhotos $photos, ListingDescription $descriptions, OfferingTypeSelection $offeringTypes, ProductCategorySelection $productCategories): RedirectResponse
    {
        $data = $this->validatedLocalBusiness($request, $descriptions, $localBusiness);
        $photoData = $photos->validate($request, $localBusiness);
        try {
            $removedPaths = DB::transaction(function () use ($localBusiness, $data, $request, $photos, $photoData, $offeringTypes, $productCategories): array {
                $locked = LocalBusiness::query()->whereKey($localBusiness->id)->lockForUpdate()->firstOrFail();
                abort_unless($locked->version === $request->integer('version'), 409, 'This local business has changed. Reload it before editing.');
                $locked->fill($data['attributes']);
                $locked->forceFill(['version' => $locked->version + 1])->save();
                $locked->offeringTypes()->sync($offeringTypes->ids($data['offering_type_ids'], $data['new_offering_type_name']));
                $locked->villages()->sync($data['village_ids']);
                $locked->villagers()->sync($data['villager_ids']);
                $locked->productCategories()->sync($productCategories->ids($data['product_category_ids'], $data['new_product_category_name']));
                $removedPaths = $photos->updateExisting($locked->load('photos'), $photoData);
                $photos->save($locked, $photoData);
                Log::info('Local business updated by admin.', ['local_business_id' => $locked->id, 'admin_id' => $request->attributes->get('admin_identity')['user']->id, 'status' => $locked->status, 'version' => $locked->version]);

                return $removedPaths;
            }, 3);
        } catch (\Throwable $exception) {
            $photos->cleanup();
            throw $exception;
        }
        Storage::disk('local')->delete($removedPaths);

        return redirect()->route('admin.local-businesses.show', $localBusiness)->with('status', 'Local business updated. Approval status is unchanged.');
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

    public function reactivate(Request $request, LocalBusiness $localBusiness): RedirectResponse
    {
        return $this->transition($request, $localBusiness, ['deactivated'], 'approved')->with('status', 'Local business reactivated.');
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
            'productCategories' => ProductCategory::query()->where('status', 'active')->orderBy('name')->get(['id', 'name']),
            'admin' => $request->attributes->get('admin_identity')['user'],
        ];
    }

    /** @return array{attributes: array<string, mixed>, village_ids: array<int, int|string>, villager_ids: array<int, int|string>, offering_type_ids: array<int, int|string>, new_offering_type_name: ?string, product_category_ids: array<int, int|string>, new_product_category_name: ?string} */
    private function validatedLocalBusiness(Request $request, ListingDescription $descriptions, ?LocalBusiness $localBusiness = null): array
    {
        return app(AdminContentForms::class)->localBusiness($request, $descriptions, $localBusiness);
    }

    /** @param list<string> $from */
    private function transition(Request $request, LocalBusiness $localBusiness, array $from, string $to): RedirectResponse
    {
        abort_if(array_diff(array_keys($request->except('_token')), ['version']) !== [], 422);
        $request->validate(['version' => ['required', 'integer', 'min:1']]);
        $this->changeStatus($request->attributes->get('admin_identity')['user'], $localBusiness, $from, $to, $request->integer('version'));

        return redirect()->route('admin.local-businesses.show', $localBusiness)->with('status', 'Local business '.($to === 'deapproved' ? 'disapproved' : $to).'.');
    }

    /** @param list<string> $from */
    private function changeStatus(User $admin, LocalBusiness $localBusiness, array $from, string $to, int $expectedVersion): void
    {
        DB::transaction(function () use ($admin, $localBusiness, $from, $to, $expectedVersion): void {
            $locked = LocalBusiness::query()->whereKey($localBusiness->id)->lockForUpdate()->firstOrFail();
            abort_unless($locked->version === $expectedVersion && in_array($locked->status, $from, true), 409, 'This local business has changed. Reload it before continuing.');
            if ($to === 'approved') {
                app(ContentOwnership::class)->assertPublishable($locked);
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
            Log::info('Local business status changed.', ['local_business_id' => $locked->id, 'status' => $to, 'admin_id' => $admin->id, 'version' => $locked->version]);
        }, 3);
    }
}
