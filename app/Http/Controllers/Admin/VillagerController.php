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
            'admin' => $request->attributes->get('admin_identity')['user'],
        ]);
    }

    public function store(Request $request): RedirectResponse
    {
        abort_if(array_diff(array_keys($request->except('_token')), ['first_name', 'last_name', 'phone', 'email', 'state_id', 'district_id', 'village_id']) !== [], 422);
        $data = $request->validate([
            'first_name' => ['required', 'string', 'max:40'],
            'last_name' => ['nullable', 'string', 'max:40'],
            'phone' => ['required', 'regex:/\\A[6-9][0-9]{9}\\z/', Rule::unique('villager_profiles', 'phone')],
            'email' => ['nullable', 'email', 'max:255', Rule::unique('users', 'email')],
            'state_id' => ['nullable', 'required_with:district_id,village_id', 'integer', Rule::exists('states', 'id')->where('status', 'active')],
            'district_id' => ['nullable', 'required_with:village_id', 'integer', Rule::exists('districts', 'id')->where('state_id', $request->input('state_id'))->where('status', 'active')],
            'village_id' => ['nullable', 'integer', Rule::exists('villages', 'id')->where('state_id', $request->input('state_id'))->where('district_id', $request->input('district_id'))->where('status', 'active')],
        ]);

        $profile = DB::transaction(function () use ($data): VillagerProfile {
            $user = User::create([
                'name' => trim($data['first_name'].' '.($data['last_name'] ?? '')),
                'email' => $data['email'] ?? null,
                'password' => Str::random(64),
            ]);
            $user->forceFill(['role' => 'villager'])->save();
            $profile = VillagerProfile::create([
                'user_id' => $user->id,
                'state_id' => $data['state_id'] ?? null,
                'district_id' => $data['district_id'] ?? null,
                'village_id' => $data['village_id'] ?? null,
                'address' => null,
                'phone' => $data['phone'],
            ]);
            $profile->forceFill(['submitted_at' => now()])->save();
            $profile->villages()->sync(isset($data['village_id']) ? [$data['village_id']] : []);

            return $profile;
        }, 3);

        return redirect()->route('admin.villagers.show', $profile)->with('status', 'Enterprise added. Review the registration before approval.');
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
