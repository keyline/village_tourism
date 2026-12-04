<?php

namespace App\Http\Controllers\Admin;

use App\Events\VillagerRegistrationReviewed;
use App\Http\Controllers\Controller;
use App\Models\VillagerProfile;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\View\View;

class PendingVillagerController extends Controller
{
    public function index(Request $request): View
    {
        $registrations = VillagerProfile::query()
            ->where('approval_status', 'pending')
            ->whereHas('user', fn ($query) => $query->where('role', 'villager'))
            ->with(['user:id,name', 'village:id,name,district,state'])
            ->oldest('id')
            ->paginate(15);

        return view('admin.villagers.pending', [
            'registrations' => $registrations,
            'admin' => $request->attributes->get('admin_identity')['user'],
        ]);
    }

    public function show(Request $request, VillagerProfile $villagerProfile): View
    {
        $villagerProfile->load(['user', 'village', 'reviewer']);
        abort_unless($villagerProfile->user->role === 'villager', 404);

        return view('admin.villagers.show', [
            'registration' => $villagerProfile,
            'admin' => $request->attributes->get('admin_identity')['user'],
            'canApprove' => $villagerProfile->approval_status === 'pending' && $villagerProfile->user->is_active && $villagerProfile->village->status === 'active',
        ]);
    }

    public function approve(Request $request, VillagerProfile $villagerProfile): RedirectResponse
    {
        abort_if($request->except('_token') !== [], 422);

        return $this->decide($request, $villagerProfile, 'approved');
    }

    public function reject(Request $request, VillagerProfile $villagerProfile): RedirectResponse
    {
        abort_if(array_diff(array_keys($request->except('_token')), ['rejection_reason']) !== [], 422);
        $request->validate(['rejection_reason' => ['nullable', 'string', 'max:1000']]);

        return $this->decide($request, $villagerProfile, 'rejected');
    }

    private function decide(Request $request, VillagerProfile $villagerProfile, string $decision): RedirectResponse
    {
        DB::transaction(function () use ($request, $villagerProfile, $decision): void {
            $registration = VillagerProfile::query()->whereKey($villagerProfile->id)->lockForUpdate()->firstOrFail();
            abort_unless($registration->approval_status === 'pending', 409);

            $villager = $registration->user()->lockForUpdate()->firstOrFail();
            abort_unless($villager->role === 'villager', 404);

            if ($decision === 'approved') {
                $village = $registration->village()->lockForUpdate()->firstOrFail();
                abort_unless($villager->is_active && $village->status === 'active', 409);
            }

            $registration->approval_status = $decision;
            $registration->reviewed_by = $request->attributes->get('admin_identity')['user']->id;
            $registration->reviewed_at = now();
            $registration->rejection_reason = $decision === 'rejected' ? $request->input('rejection_reason') : null;
            $registration->save();

            VillagerRegistrationReviewed::dispatch($registration->id, $registration->reviewed_by, $decision);
        });

        return redirect()->route('admin.villagers.show', $villagerProfile)->with('status', 'Registration '.($decision === 'approved' ? 'approved' : 'rejected').'.');
    }
}
