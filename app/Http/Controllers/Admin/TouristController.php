<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\TouristProfile;
use App\Models\User;
use App\Rules\PhoneNumber;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;
use Illuminate\View\View;

class TouristController extends Controller
{
    public function index(Request $request): View
    {
        $filters = $request->validate([
            'search' => ['nullable', 'string', 'max:100'],
            'status' => ['nullable', Rule::in(['active', 'deactivated'])],
        ]);

        return view('admin.tourists.index', [
            'tourists' => TouristProfile::query()->whereHas('user', fn ($query) => $query->where('role', 'tourist'))
                ->with('user:id,name,email,is_active')
                ->when($filters['search'] ?? null, fn ($query, $search) => $query->whereHas('user', fn ($user) => $user->where('name', 'like', '%'.$search.'%')->orWhere('email', 'like', '%'.$search.'%')))
                ->when($filters['status'] ?? null, fn ($query, $status) => $query->where('status', $status))
                ->latest('id')->paginate(15)->withQueryString(),
            'filters' => $filters,
            'admin' => $request->attributes->get('admin_identity')['user'],
        ]);
    }

    public function create(Request $request): View
    {
        return view('admin.tourists.form', ['admin' => $request->attributes->get('admin_identity')['user']]);
    }

    public function store(Request $request): RedirectResponse
    {
        $data = $this->validatedDetails($request);
        $tourist = DB::transaction(function () use ($request, $data): TouristProfile {
            $user = User::query()->create(['name' => $data['name'], 'email' => $data['email'], 'password' => Str::random(64)]);
            $user->forceFill(['role' => 'tourist', 'is_active' => true])->save();
            $tourist = new TouristProfile;
            $tourist->fill(['user_id' => $user->id, 'phone' => $data['phone'], 'address' => $data['address']]);
            $tourist->forceFill(['created_by' => $request->attributes->get('admin_identity')['user']->id])->save();
            Log::info('Tourist added.', ['tourist_profile_id' => $tourist->id, 'admin_id' => $tourist->created_by]);

            return $tourist;
        }, 3);

        return redirect()->route('admin.tourists.show', $tourist)->with('status', 'Tourist added.');
    }

    public function show(Request $request, TouristProfile $tourist): View
    {
        $tourist->load('user');
        abort_unless($tourist->user->role === 'tourist', 404);

        return view('admin.tourists.show', [
            'tourist' => $tourist,
            'admin' => $request->attributes->get('admin_identity')['user'],
        ]);
    }

    public function edit(Request $request, TouristProfile $tourist): View
    {
        $tourist->load('user');
        abort_unless($tourist->user->role === 'tourist', 404);
        abort_if($tourist->status === 'deactivated', 409);

        return view('admin.tourists.form', ['tourist' => $tourist, 'admin' => $request->attributes->get('admin_identity')['user']]);
    }

    public function update(Request $request, TouristProfile $tourist): RedirectResponse
    {
        $tourist->load('user');
        abort_unless($tourist->user->role === 'tourist', 404);
        $data = $this->validatedDetails($request, $tourist);
        DB::transaction(function () use ($request, $tourist, $data): void {
            $locked = TouristProfile::query()->whereKey($tourist->id)->lockForUpdate()->firstOrFail();
            abort_unless($locked->version === $request->integer('version') && $locked->status !== 'deactivated', 409, 'This tourist has changed. Reload it before editing.');
            $user = User::query()->whereKey($locked->user_id)->lockForUpdate()->firstOrFail();
            abort_unless($user->role === 'tourist', 404);
            $previousEmail = $user->email;
            $user->fill(['name' => $data['name'], 'email' => $data['email']]);
            if ($user->isDirty('email')) {
                $user->forceFill(['email_verified_at' => null]);
                DB::table('tourist_sessions')->where('user_id', $user->id)->delete();
                DB::table('tourist_otp_challenges')->whereIn('email', [$previousEmail, $data['email']])->update(['consumed_at' => now(), 'updated_at' => now()]);
            }
            $user->save();
            $locked->fill(['phone' => $data['phone'], 'address' => $data['address']]);
            $locked->forceFill(['version' => $locked->version + 1])->save();
            Log::info('Tourist updated.', ['tourist_profile_id' => $locked->id, 'admin_id' => $request->attributes->get('admin_identity')['user']->id]);
        }, 3);

        return redirect()->route('admin.tourists.show', $tourist)->with('status', 'Tourist updated.');
    }

    public function deactivate(Request $request, TouristProfile $tourist): RedirectResponse
    {
        abort_if(array_diff(array_keys($request->except('_token')), ['version']) !== [], 422);
        $request->validate(['version' => ['required', 'integer', 'min:1']]);
        DB::transaction(function () use ($request, $tourist): void {
            $locked = TouristProfile::query()->whereKey($tourist->id)->lockForUpdate()->firstOrFail();
            abort_unless($locked->version === $request->integer('version') && $locked->status === 'active', 409, 'This tourist has changed. Reload it before continuing.');
            $user = User::query()->whereKey($locked->user_id)->lockForUpdate()->firstOrFail();
            abort_unless($user->role === 'tourist', 404);
            $locked->forceFill([
                'status' => 'deactivated',
                'version' => $locked->version + 1,
                'deactivated_by' => $request->attributes->get('admin_identity')['user']->id,
                'deactivated_at' => now(),
            ])->save();
            $user->forceFill(['is_active' => false])->save();
            DB::table('tourist_sessions')->where('user_id', $user->id)->delete();
            DB::table('tourist_otp_challenges')->where('email', $user->email)->update(['consumed_at' => now(), 'updated_at' => now()]);
            Log::info('Tourist deactivated.', ['tourist_profile_id' => $locked->id, 'admin_id' => $request->attributes->get('admin_identity')['user']->id]);
        }, 3);

        return redirect()->route('admin.tourists.show', $tourist)->with('status', 'Tourist deactivated.');
    }

    /** @return array{name: string, email: string, phone: string, address: string} */
    private function validatedDetails(Request $request, ?TouristProfile $tourist = null): array
    {
        abort_if(array_diff(array_keys($request->except('_token', '_method')), ['name', 'email', 'phone', 'address', 'version']) !== [], 422);

        $data = $request->validate([
            'name' => ['required', 'string', 'max:255'],
            'email' => ['required', 'email:rfc', 'max:255', Rule::unique('users', 'email')->ignore($tourist?->user_id)],
            'phone' => ['nullable', 'string', 'max:30', new PhoneNumber],
            'address' => ['nullable', 'string', 'max:1000'],
            'version' => [$tourist ? 'required' : 'prohibited', 'integer', 'min:1'],
        ]);

        return [...$data, 'phone' => $data['phone'] ?? '', 'address' => $data['address'] ?? ''];
    }
}
