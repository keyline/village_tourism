<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Village;
use App\Models\VillagerProfile;
use App\Services\VillagerAdministration;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;
use Illuminate\View\View;

class VillagerManagementController extends Controller
{
    public function edit(Request $request, VillagerProfile $villagerProfile): View
    {
        $villagerProfile->load(['user', 'village', 'villages']);
        abort_unless($villagerProfile->user->role === 'villager', 404);

        return view('admin.villagers.form', [
            'registration' => $villagerProfile,
            'villages' => Village::query()->where(fn ($query) => $query->active()->orWhereIn('id', $villagerProfile->villages->pluck('id')->push($villagerProfile->village_id)))->orderBy('state')->orderBy('name')->get(),
            'guideTypes' => VillagerProfile::GUIDE_TYPES,
            'admin' => $request->attributes->get('admin_identity')['user'],
        ]);
    }

    public function update(Request $request, VillagerProfile $villagerProfile, VillagerAdministration $administration): RedirectResponse
    {
        $this->validateVersion($request, ['name', 'address', 'village_id', 'village_ids', 'villager_type', 'guide_type', 'other_type']);
        $data = $request->validate([
            'name' => ['required', 'string', 'max:80'],
            'address' => ['nullable', 'string', 'min:10', 'max:300'],
            'village_id' => ['required_without:village_ids', 'integer', Rule::exists('villages', 'id')],
            'village_ids' => ['required_without:village_id', 'array', 'min:1'],
            'village_ids.*' => ['required', 'integer', 'distinct', Rule::exists('villages', 'id')],
            'villager_type' => ['sometimes', 'required', Rule::in(VillagerProfile::VILLAGER_TYPES)],
            'guide_type' => [Rule::requiredIf($request->input('villager_type') === 'Guide Tour Agency'), 'nullable', Rule::in(VillagerProfile::GUIDE_TYPES)],
            'other_type' => [Rule::requiredIf($request->input('villager_type') === 'Others'), 'nullable', 'string', 'max:100'],
        ]);
        $administration->update($villagerProfile, $request->integer('submission_version'), $data, $request->attributes->get('admin_identity')['user']);

        return redirect()->route('admin.villagers.show', $villagerProfile)->with('status', 'Villager details updated.');
    }

    public function disable(Request $request, VillagerProfile $villagerProfile, VillagerAdministration $administration): RedirectResponse
    {
        $this->validateVersion($request);
        $administration->setActive($villagerProfile, $request->integer('submission_version'), false, $request->attributes->get('admin_identity')['user']);

        return redirect()->route('admin.villagers.pending')->with('status', 'Villager disabled. App access has been revoked.');
    }

    public function enable(Request $request, VillagerProfile $villagerProfile, VillagerAdministration $administration): RedirectResponse
    {
        $this->validateVersion($request);
        $administration->setActive($villagerProfile, $request->integer('submission_version'), true, $request->attributes->get('admin_identity')['user']);

        return redirect()->route('admin.villagers.pending')->with('status', 'Villager enabled. Approval status is unchanged.');
    }

    public function destroy(Request $request, VillagerProfile $villagerProfile, VillagerAdministration $administration): RedirectResponse
    {
        $this->validateVersion($request);
        $administration->remove($villagerProfile, $request->integer('submission_version'), $request->attributes->get('admin_identity')['user']);

        return redirect()->route('admin.villagers.pending')->with('status', 'Villager removed. Registration and review history have been retained.');
    }

    /** @param list<string> $fields */
    private function validateVersion(Request $request, array $fields = []): void
    {
        abort_if(array_diff(array_keys($request->except('_token', '_method')), [...$fields, 'submission_version']) !== [], 422);
        $request->validate(['submission_version' => ['required', 'integer', 'min:1']]);
    }
}
