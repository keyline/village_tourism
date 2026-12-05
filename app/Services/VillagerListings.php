<?php

namespace App\Services;

use App\Models\Category;
use App\Models\Listing;
use App\Models\Village;
use App\Models\VillagerProfile;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Validation\ValidationException;
use Throwable;

class VillagerListings
{
    public function owner(Request $request, bool $lock = false): VillagerProfile
    {
        $phone = $request->attributes->get('villager_phone');
        if ($lock) {
            DB::table('villager_otp_challenges')->where('phone', $phone)->lockForUpdate()->first();
            $session = DB::table('villager_sessions')->where('token_hash', $request->attributes->get('villager_session_hash'))
                ->where('expires_at', '>', now())->lockForUpdate()->first();
            abort_unless($session, 401, 'Please sign in again.');
        }
        $query = VillagerProfile::query()->where('phone', $phone);
        $profile = ($lock ? $query->lockForUpdate() : $query)->first();
        abort_unless($profile, 403, 'Your villager profile must be approved first.');
        $userQuery = $profile->user();
        $user = ($lock ? $userQuery->lockForUpdate() : $userQuery)->firstOrFail();
        abort_unless($user->is_active && $user->role === 'villager', 403, 'This villager account is unavailable.');
        abort_unless($profile->approval_status === 'approved', 403, 'Your villager profile must be approved first.');
        $profile->setRelation('user', $user);

        return $profile;
    }

    /** @param array<string, mixed> $data */
    public function save(Request $request, array $data, ?int $id = null, bool $reactivate = false): Listing
    {
        $photos = app(ListingPhotos::class);
        $written = [];
        $removed = [];
        try {
            $saved = DB::transaction(function () use ($request, $data, $id, $reactivate, $photos, &$written, &$removed): Listing {
                $owner = $this->owner($request, true);
                $village = Village::query()->active()->whereKey($owner->village_id)->lockForUpdate()->first();
                abort_unless($village, 422, 'Your village is currently unavailable. Contact the SETU team.');
                $category = Category::query()->active()->whereKey($data['category_id'])->lockForUpdate()->first();
                abort_unless($category, 422, 'This category is unavailable. Choose another category.');
                if (! $category->supportsType($data['type'])) {
                    throw ValidationException::withMessages(['category_id' => 'Select a category available for this listing type.']);
                }
                $listing = $id === null ? new Listing : Listing::query()->where('villager_profile_id', $owner->id)->whereKey($id)->lockForUpdate()->firstOrFail();
                if ($listing->exists) {
                    abort_unless(($listing->status === 'retired') === $reactivate, 409, 'Use Reactivate listing for an inactive listing. Reload if its status has changed.');
                    abort_unless($listing->submission_version === (int) $data['submission_version'], 409, 'This listing has changed. Reload it before editing.');
                    abort_unless($listing->type === $data['type'], 409, 'Create a new listing to use another type.');
                }
                $data['event_date'] = $data['type'] === 'event' ? Carbon::parse($data['event_date'])->utc() : null;
                $data['event_end_date'] = $data['type'] === 'event' && ! empty($data['event_end_date']) ? Carbon::parse($data['event_end_date'])->utc() : null;
                $data['event_venue'] = $data['type'] === 'event' ? $data['event_venue'] : null;
                $previousPhotos = $listing->photos ?? [];
                $data['photos'] = $photos->store($data['photos'], $previousPhotos, $written);
                $removed = array_values(array_diff($previousPhotos, $data['photos']));
                unset($data['submission_version']);
                $listing->fill($data);
                $listing->forceFill([
                    'villager_profile_id' => $owner->id, 'village_id' => $village->id,
                    'status' => 'pending', 'rejection_reason' => null,
                    'reviewed_by' => null, 'reviewed_at' => null,
                    'submission_version' => ($listing->submission_version ?? 0) + 1,
                    'submitted_at' => now(),
                ])->save();
                Log::info($reactivate ? 'Listing reactivated for review.' : 'Listing submitted for review.', ['listing_id' => $listing->id, 'villager_profile_id' => $owner->id, 'version' => $listing->submission_version]);

                return $listing->refresh()->load(['owner.user', 'village', 'category']);
            }, 3);
        } catch (Throwable $error) {
            $photos->discard($written);
            throw $error;
        }
        $photos->discard(array_values(array_diff($written, $saved->photos)));
        $photos->discard($removed);

        return $saved;
    }

    public function deactivate(Request $request, int $id, int $version): Listing
    {
        return DB::transaction(function () use ($request, $id, $version): Listing {
            $owner = $this->owner($request, true);
            $listing = Listing::query()->where('villager_profile_id', $owner->id)->whereKey($id)->lockForUpdate()->firstOrFail();
            abort_unless($listing->submission_version === $version && $listing->status !== 'retired', 409, 'This listing has changed. Reload it before continuing.');
            $listing->forceFill(['status' => 'retired', 'submission_version' => $version + 1])->save();
            Log::info('Listing deactivated.', ['listing_id' => $listing->id, 'villager_profile_id' => $owner->id, 'version' => $listing->submission_version]);

            return $listing->load(['owner.user', 'village', 'category']);
        }, 3);
    }
}
