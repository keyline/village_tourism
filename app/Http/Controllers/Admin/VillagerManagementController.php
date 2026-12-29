<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\District;
use App\Models\State;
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
            'states' => State::query()->where(fn ($query) => $query->where('status', 'active')->orWhere('id', $villagerProfile->state_id))->orderBy('name')->get(['id', 'name']),
            'districts' => District::query()->where(fn ($query) => $query->where('status', 'active')->orWhere('id', $villagerProfile->district_id))->orderBy('name')->get(['id', 'state_id', 'name']),
            'villages' => Village::query()->where(fn ($query) => $query->active()->orWhere('id', $villagerProfile->village_id))->whereNotNull('state_id')->whereNotNull('district_id')->orderBy('name')->get(['id', 'name', 'state_id', 'district_id']),
            'admin' => $request->attributes->get('admin_identity')['user'],
        ]);
    }

    public function update(Request $request, VillagerProfile $villagerProfile, VillagerAdministration $administration): RedirectResponse
    {
        $this->validateVersion($request, ['name', 'email', 'phone', 'address', 'state_id', 'district_id', 'village_id']);
        $districtRule = Rule::exists('districts', 'id')->where(fn ($query) => $query->where('status', 'active')->orWhere('id', $villagerProfile->district_id));
        $villageRule = Rule::exists('villages', 'id')->where(fn ($query) => $query->where('status', 'active')->orWhere('id', $villagerProfile->village_id));
        if ($request->filled('state_id')) {
            $districtRule->where('state_id', $request->input('state_id'));
            $villageRule->where('state_id', $request->input('state_id'));
        }
        if ($request->filled('district_id')) {
            $villageRule->where('district_id', $request->input('district_id'));
        }
        $data = $request->validate([
            'name' => ['required', 'string', 'max:80'],
            'email' => ['nullable', 'email', 'max:255', Rule::unique('users', 'email')->ignore($villagerProfile->user_id)],
            'phone' => ['sometimes', 'required', 'string', 'regex:/\\A[6-9][0-9]{9}\\z/', Rule::unique('villager_profiles', 'phone')->ignore($villagerProfile->id)],
            'address' => ['nullable', 'string', 'min:10', 'max:300'],
            'state_id' => ['nullable', 'integer', Rule::exists('states', 'id')->where(fn ($query) => $query->where('status', 'active')->orWhere('id', $villagerProfile->state_id))],
            'district_id' => ['nullable', 'integer', $districtRule],
            'village_id' => ['nullable', 'integer', $villageRule],
        ]);
        $administration->update($villagerProfile, $request->integer('submission_version'), $data, $request->attributes->get('admin_identity')['user']);

        return redirect()->route('admin.villagers.show', $villagerProfile)->with('status', 'Enterprise details updated.');
    }

    public function disable(Request $request, VillagerProfile $villagerProfile, VillagerAdministration $administration): RedirectResponse
    {
        $this->validateVersion($request);
        $administration->setActive($villagerProfile, $request->integer('submission_version'), false, $request->attributes->get('admin_identity')['user']);

        return redirect()->route('admin.villagers.pending')->with('status', 'Enterprise disabled. App access has been revoked.');
    }

    public function enable(Request $request, VillagerProfile $villagerProfile, VillagerAdministration $administration): RedirectResponse
    {
        $this->validateVersion($request);
        $administration->setActive($villagerProfile, $request->integer('submission_version'), true, $request->attributes->get('admin_identity')['user']);

        return redirect()->route('admin.villagers.pending')->with('status', 'Enterprise enabled. Approval status is unchanged.');
    }

    public function destroy(Request $request, VillagerProfile $villagerProfile, VillagerAdministration $administration): RedirectResponse
    {
        $this->validateVersion($request);
        $administration->remove($villagerProfile, $request->integer('submission_version'), $request->attributes->get('admin_identity')['user']);

        return redirect()->route('admin.villagers.pending')->with('status', 'Enterprise removed. Registration and review history have been retained.');
    }

    /** @param list<string> $fields */
    private function validateVersion(Request $request, array $fields = []): void
    {
        abort_if(array_diff(array_keys($request->except('_token', '_method')), [...$fields, 'submission_version']) !== [], 422);
        $request->validate(['submission_version' => ['required', 'integer', 'min:1']]);
    }
}
