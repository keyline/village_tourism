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
        $request->validate(['status' => ['nullable', 'in:pending,approved,rejected,all,active,inactive'], 'search' => ['nullable', 'string', 'max:100']]);
        $status = $request->input('status') ?? 'all';
        $search = trim($request->string('search')->toString());
        $registrations = VillagerProfile::query()
            ->when(in_array($status, ['pending', 'approved', 'rejected'], true), fn ($query) => $query->where('approval_status', $status))
            ->when(in_array($status, ['active', 'inactive'], true), fn ($query) => $query->whereHas('user', fn ($query) => $query->where('is_active', $status === 'active')))
            ->when($search !== '', function ($query) use ($search): void {
                $query->where(function ($query) use ($search): void {
                    $query->where('phone', 'like', "%{$search}%")
                        ->orWhereHas('user', fn ($query) => $query->where('name', 'like', "%{$search}%"))
                        ->orWhereHas('village', fn ($query) => $query->where('name', 'like', "%{$search}%"));
                });
            })
            ->whereHas('user', fn ($query) => $query->where('role', 'villager'))
            ->with(['user:id,name,is_active', 'village:id,name,district,state'])
            ->oldest('id')
            ->paginate(15)->withQueryString();

        return view('admin.villagers.pending', [
            'registrations' => $registrations,
            'status' => $status,
            'search' => $search,
            'admin' => $request->attributes->get('admin_identity')['user'],
        ]);
    }

    public function show(Request $request, VillagerProfile $villagerProfile): View
    {
        $villagerProfile->load(['user', 'village', 'villages', 'reviewer']);
        abort_unless($villagerProfile->user->role === 'villager', 404);

        return view('admin.villagers.show', [
            'registration' => $villagerProfile,
            'reviews' => DB::table('villager_application_reviews')->where('villager_profile_id', $villagerProfile->id)->orderByDesc('submission_version')->get(),
            'admin' => $request->attributes->get('admin_identity')['user'],
            'canApprove' => $villagerProfile->approval_status === 'pending' && $villagerProfile->user->is_active && (! $villagerProfile->village || $villagerProfile->village->status === 'active'),
        ]);
    }

    public function approve(Request $request, VillagerProfile $villagerProfile): RedirectResponse
    {
        abort_if(array_diff(array_keys($request->except('_token')), ['submission_version']) !== [], 422);
        $request->validate(['submission_version' => ['required', 'integer', 'min:1']]);

        return $this->decide($request, $villagerProfile, 'approved');
    }

    public function reject(Request $request, VillagerProfile $villagerProfile): RedirectResponse
    {
        abort_if(array_diff(array_keys($request->except('_token')), ['rejection_reason', 'submission_version']) !== [], 422);
        $request->validate(['rejection_reason' => ['nullable', 'string', 'max:1000'], 'submission_version' => ['required', 'integer', 'min:1']]);

        return $this->decide($request, $villagerProfile, 'rejected');
    }

    private function decide(Request $request, VillagerProfile $villagerProfile, string $decision): RedirectResponse
    {
        DB::transaction(function () use ($request, $villagerProfile, $decision): void {
            $registration = VillagerProfile::query()->whereKey($villagerProfile->id)->lockForUpdate()->firstOrFail();
            abort_unless($registration->approval_status === 'pending' && $registration->submission_version === $request->integer('submission_version'), 409, 'This application has changed. Reload it before reviewing.');

            $villager = $registration->user()->lockForUpdate()->firstOrFail();
            abort_unless($villager->role === 'villager', 404);

            if ($decision === 'approved') {
                $village = $registration->village()->lockForUpdate()->first();
                abort_unless($villager->is_active && (! $registration->village_id || $village?->status === 'active'), 409);
            }

            DB::table('villager_application_reviews')->insert([
                'villager_profile_id' => $registration->id,
                'submission_version' => $registration->submission_version,
                'decision' => $decision,
                'reason' => $decision === 'rejected' ? $request->input('rejection_reason') : null,
                'reviewed_by' => $request->attributes->get('admin_identity')['user']->id,
                'submitted_details' => json_encode(['name' => $villager->name, 'address' => $registration->address, 'village_id' => $registration->village_id], JSON_THROW_ON_ERROR),
                'created_at' => now(),
            ]);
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
