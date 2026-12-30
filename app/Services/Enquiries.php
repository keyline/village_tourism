<?php

namespace App\Services;

use App\Http\Resources\TouristListingResource;
use App\Models\Enquiry;
use App\Models\TouristProfile;
use App\Models\User;
use App\Models\VillagerProfile;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Collection;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;

class Enquiries
{
    public function __construct(private TouristCatalog $catalog, private VillagerListings $identities, private AdminToken $tokens, private ActivityNotifications $notifications) {}

    /** @return Collection<int, VillagerProfile> */
    public function recipients(Model $record): Collection
    {
        $record->loadMissing(['creator.villagerProfile', 'villagers.user']);
        $creator = $record->creator;
        if (! $creator || ! $creator->is_active) {
            return new Collection;
        }
        $profiles = match ($creator->role) {
            'villager' => new Collection($creator->villagerProfile ? [$creator->villagerProfile->setRelation('user', $creator)] : []),
            'super_admin' => $record->villagers,
            default => new Collection,
        };

        return $profiles->filter(fn (VillagerProfile $profile): bool => ! $profile->trashed() && $profile->approval_status === 'approved'
            && $profile->user?->role === 'villager' && $profile->user->is_active)->unique('id')->values();
    }

    /** @param array{name: string, phone?: ?string, message: string, request_key: string} $data */
    public function submit(Request $request, string $module, int $content, array $data): Enquiry
    {
        return DB::transaction(function () use ($request, $module, $content, $data): Enquiry {
            $original = $request->attributes->get('tourist_profile');
            $user = User::query()->whereKey($original->user_id)->lockForUpdate()->firstOrFail();
            $profile = TouristProfile::query()->whereKey($original->id)->lockForUpdate()->firstOrFail();
            abort_unless($user->role === 'tourist' && $user->is_active && $profile->status === 'active', 403, 'This tourist account is unavailable.');
            abort_unless(DB::table('tourist_sessions')->where('token_hash', $request->attributes->get('tourist_session_hash'))
                ->where('user_id', $user->id)->where('email', $user->email)->where('expires_at', '>', now())->lockForUpdate()->first(), 401, 'Please sign in again.');
            $existing = Enquiry::query()->where('tourist_profile_id', $profile->id)->where('request_key', $data['request_key'])->first();
            if ($existing) {
                abort_unless($existing->module === $module && (int) $existing->content_id === $content
                    && $existing->name === $data['name'] && ($existing->phone ?? '') === ($data['phone'] ?? '') && $existing->message === $data['message'],
                    409, 'This enquiry was already sent with different details. Start a new enquiry.');

                return $existing;
            }
            $record = $this->catalog->query($module)->whereKey($content)->lockForUpdate()->firstOrFail();
            $record->load($this->catalog->relations($module));
            $recipientIds = $this->recipients($record)->modelKeys();
            $recipients = VillagerProfile::query()->whereKey($recipientIds)->where('approval_status', 'approved')->lockForUpdate()->get();
            $users = User::query()->whereKey($recipients->pluck('user_id'))->where('role', 'villager')->where('is_active', true)->lockForUpdate()->pluck('id');
            $recipients = $recipients->whereIn('user_id', $users);
            $summary = (new TouristListingResource($record))->resolve($request);
            $location = collect([...array_column($summary['villages'], 'name'), $summary['district']['name'], $summary['state']['name']])->filter()->unique()->join(', ');
            $enquiry = new Enquiry;
            $enquiry->fill(['name' => $data['name'], 'phone' => $data['phone'] ?? null, 'message' => $data['message']]);
            $enquiry->forceFill(['tourist_profile_id' => $profile->id, 'request_key' => $data['request_key'],
                'email' => $user->email, 'module' => $module, 'content_id' => $content,
                'listing_name' => $record->name, 'listing_location' => Str::limit($location, 500, ''), 'status' => 'pending'])->save();
            $enquiry->recipients()->attach($recipients->modelKeys());
            $this->notifications->enquiryReceived($enquiry, $recipients->pluck('user_id'));

            return $enquiry;
        }, 3);
    }

    public function reply(Request $request, int $id, string $message): Enquiry
    {
        return DB::transaction(function () use ($request, $id, $message): Enquiry {
            $owner = $this->identities->owner($request, true);
            $enquiry = Enquiry::query()
                ->whereHas('recipients', fn ($query) => $query->where('villager_profiles.id', $owner->id))
                ->lockForUpdate()->findOrFail($id);

            return $this->saveReply($enquiry, $owner->user, $message, $owner->user->name ?: 'Host');
        }, 3);
    }

    public function replyAsAdmin(Request $request, int $id, string $message): Enquiry
    {
        return DB::transaction(function () use ($request, $id, $message): Enquiry {
            $admin = $this->verifiedAdmin($request);
            $enquiry = Enquiry::query()->lockForUpdate()->findOrFail($id);

            return $this->saveReply($enquiry, $admin, $message, 'SETU team');
        }, 3);
    }

    /** @return Builder<VillagerProfile> */
    public function assignmentCandidates(Enquiry $enquiry): Builder
    {
        $record = $this->catalog->query($enquiry->module)->find($enquiry->content_id);
        $villageIds = $record?->villages()->where(fn (Builder $query) => $this->catalog->activeVillage($query))->pluck('villages.id')->all() ?? [];

        return VillagerProfile::query()->where('approval_status', 'approved')
            ->whereHas('user', fn ($query) => $query->where('role', 'villager')->where('is_active', true))
            ->where(fn ($query) => $query->whereIn('village_id', $villageIds)
                ->orWhereHas('villages', fn ($villages) => $villages->whereKey($villageIds)));
    }

    /** @param list<int> $ids */
    public function assignAsAdmin(Request $request, int $id, array $ids): void
    {
        DB::transaction(function () use ($request, $id, $ids): void {
            $admin = $this->verifiedAdmin($request);
            $enquiry = Enquiry::query()->lockForUpdate()->findOrFail($id);
            abort_unless($enquiry->status === 'pending' && ! $enquiry->recipients()->exists(), 409, 'This enquiry has already been answered or assigned. Refresh to see its current status.');
            $this->catalog->query($enquiry->module)->whereKey($enquiry->content_id)->lockForUpdate()->firstOrFail();
            $recipients = $this->assignmentCandidates($enquiry)->whereKey($ids)->lockForUpdate()->get();
            $users = User::query()->whereKey($recipients->pluck('user_id'))->where('role', 'villager')->where('is_active', true)->lockForUpdate()->pluck('id');
            $recipients = $recipients->whereIn('user_id', $users);
            if ($recipients->count() !== count($ids)) {
                throw ValidationException::withMessages(['villager_ids' => 'Choose approved, active enterprises linked to the villages for this listing.']);
            }
            $enquiry->recipients()->attach($recipients->modelKeys());
            $this->notifications->enquiryReceived($enquiry, $recipients->pluck('user_id'));
            Log::info('Enquiry assigned.', ['enquiry_id' => $enquiry->id, 'admin_id' => $admin->id, 'villager_ids' => $recipients->modelKeys()]);
        }, 3);
    }

    private function verifiedAdmin(Request $request): User
    {
        $identity = $request->attributes->get('admin_identity');
        abort_unless($identity, 403);
        $admin = User::query()->lockForUpdate()->findOrFail($identity['user']->id);
        $verified = $this->tokens->verify($request->cookie('admin_token'));
        abort_unless($verified && $verified['user']->id === $admin->id, 403, 'Please sign in again.');

        return $admin;
    }

    private function saveReply(Enquiry $enquiry, User $responder, string $message, string $displayName): Enquiry
    {
        if ($enquiry->status === 'replied') {
            abort_unless($enquiry->replied_by === $responder->id && $enquiry->reply_message === $message,
                409, 'This enquiry has already been answered. Refresh to see the reply.');

            return $enquiry;
        }
        abort_unless($enquiry->status === 'pending', 409, 'This enquiry cannot receive a reply.');
        $enquiry->forceFill([
            'reply_message' => $message, 'replied_by' => $responder->id,
            'replied_name' => $displayName, 'replied_at' => now(), 'status' => 'replied',
        ])->save();
        $this->notifications->enquiryReplied($enquiry);
        Log::info('Enquiry replied.', ['enquiry_id' => $enquiry->id, 'responder_id' => $responder->id, 'responder_role' => $responder->role]);

        return $enquiry;
    }
}
