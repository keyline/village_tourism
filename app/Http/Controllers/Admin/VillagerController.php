<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\District;
use App\Models\State;
use App\Models\User;
use App\Models\Village;
use App\Models\VillagerProfile;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;
use Illuminate\View\View;

class VillagerController extends Controller
{
    public function create(Request $request): View
    {
        return view('admin.villagers.create', [
            'states' => State::query()->where('status', 'active')->orderBy('name')->get(['id', 'name']),
            'districts' => District::query()->where('status', 'active')->orderBy('name')->get(['id', 'state_id', 'name']),
            'villages' => Village::query()->active()->whereNotNull('state_id')->whereNotNull('district_id')->orderBy('name')->get(['id', 'name', 'state_id', 'district_id']),
            'guideTypes' => VillagerProfile::GUIDE_TYPES,
            'admin' => $request->attributes->get('admin_identity')['user'],
        ]);
    }

    public function store(Request $request): RedirectResponse
    {
        abort_if(array_diff(array_keys($request->except('_token')), ['first_name', 'last_name', 'phone', 'state_id', 'district_id', 'village_ids', 'villager_type', 'guide_type', 'other_type']) !== [], 422);
        $data = $request->validate([
            'first_name' => ['required', 'string', 'max:40'],
            'last_name' => ['nullable', 'string', 'max:40'],
            'phone' => ['required', 'regex:/^[6-9][0-9]{9}$/', Rule::unique('villager_profiles', 'phone')],
            'state_id' => ['required', 'integer', Rule::exists('states', 'id')->where('status', 'active')],
            'district_id' => ['required', 'integer', Rule::exists('districts', 'id')->where('state_id', $request->input('state_id'))->where('status', 'active')],
            'village_ids' => ['required', 'array', 'list', 'min:1'],
            'village_ids.*' => ['required', 'integer', 'distinct', Rule::exists('villages', 'id')->where('state_id', $request->input('state_id'))->where('district_id', $request->input('district_id'))->where('status', 'active')],
            'villager_type' => ['required', Rule::in(['Guide Tour Agency', 'Others'])],
            'guide_type' => [Rule::requiredIf($request->input('villager_type') === 'Guide Tour Agency'), 'nullable', Rule::in(VillagerProfile::GUIDE_TYPES)],
            'other_type' => [Rule::requiredIf($request->input('villager_type') === 'Others'), 'nullable', 'string', 'max:100'],
        ]);

        $profile = DB::transaction(function () use ($data): VillagerProfile {
            $user = User::create([
                'name' => trim($data['first_name'].' '.($data['last_name'] ?? '')),
                'email' => null,
                'password' => Str::random(64),
            ]);
            $user->forceFill(['role' => 'villager'])->save();
            $profile = VillagerProfile::create([
                'user_id' => $user->id,
                'village_id' => $data['village_ids'][0],
                'address' => null,
                'phone' => $data['phone'],
            ]);
            $profile->forceFill([
                'villager_type' => $data['villager_type'],
                'guide_type' => $data['villager_type'] === 'Guide Tour Agency' ? $data['guide_type'] : null,
                'other_type' => $data['villager_type'] === 'Others' ? $data['other_type'] : null,
                'submitted_at' => now(),
            ])->save();
            $profile->villages()->sync($data['village_ids']);

            return $profile;
        }, 3);

        return redirect()->route('admin.villagers.show', $profile)->with('status', 'Villager added. Review the registration before approval.');
    }

    public function index(Request $request): View
    {
        $filters = $request->validate([
            'search' => ['nullable', 'string', 'max:100'],
            'status' => ['nullable', Rule::in(['pending', 'approved', 'rejected', 'deactivated'])],
            'village' => ['nullable', 'integer', 'exists:villages,id'],
        ]);
        $search = trim($filters['search'] ?? '');
        $status = $filters['status'] ?? '';
        $villageId = $filters['village'] ?? null;

        $registrations = VillagerProfile::query()
            ->whereHas('user', fn ($query) => $query->where('role', 'villager'))
            ->with(['user:id,name,is_active', 'village:id,name,district,state', 'villages:id,name,district,state'])
            ->when($search !== '', function ($query) use ($search): void {
                $query->where(function ($query) use ($search): void {
                    $query->whereHas('user', fn ($user) => $user->where('name', 'like', "%{$search}%"))
                        ->orWhereHas('village', fn ($village) => $village->where('name', 'like', "%{$search}%"))
                        ->orWhere('phone', 'like', "%{$search}%")
                        ->orWhere('address', 'like', "%{$search}%");
                });
            })
            ->when($status === 'deactivated', fn ($query) => $query->whereHas('user', fn ($user) => $user->where('is_active', false)))
            ->when($status !== '' && $status !== 'deactivated', fn ($query) => $query->where('approval_status', $status)->whereHas('user', fn ($user) => $user->where('is_active', true)))
            ->when($villageId, fn ($query) => $query->where(fn ($query) => $query->where('village_id', $villageId)->orWhereHas('villages', fn ($villages) => $villages->whereKey($villageId))))
            ->latest('id')->paginate(15)->withQueryString();

        return view('admin.villagers.index', [
            'registrations' => $registrations,
            'villages' => Village::query()->orderBy('name')->get(['id', 'name', 'district', 'state']),
            'search' => $search,
            'status' => $status,
            'villageId' => $villageId,
            'admin' => $request->attributes->get('admin_identity')['user'],
        ]);
    }
}
