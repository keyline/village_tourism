<?php

namespace App\Models;

use Database\Factories\AnnouncementFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;

#[Fillable(['title', 'message', 'priority', 'target_audiences', 'sending_type', 'state_id', 'district_id', 'event_id', 'starts_at', 'ends_at', 'expires_at'])]
class Announcement extends Model
{
    /** @use HasFactory<AnnouncementFactory> */
    use HasFactory;

    public function villages(): BelongsToMany
    {
        return $this->belongsToMany(Village::class);
    }

    public function selectedVillagers(): BelongsToMany
    {
        return $this->belongsToMany(VillagerProfile::class);
    }

    public function event(): BelongsTo
    {
        return $this->belongsTo(Event::class);
    }

    public function state(): BelongsTo
    {
        return $this->belongsTo(State::class);
    }

    public function district(): BelongsTo
    {
        return $this->belongsTo(District::class);
    }

    public function creator(): BelongsTo
    {
        return $this->belongsTo(User::class, 'created_by');
    }

    public function displayStatus(): string
    {
        if ($this->expires_at->isPast() || ($this->ends_at && $this->ends_at->isPast())) {
            return 'Expired';
        }

        return $this->starts_at->isFuture() ? 'Scheduled' : 'Active';
    }

    public function audienceLabel(): string
    {
        return collect($this->target_audiences ?? [])->map(fn (string $audience): string => match ($audience) {
            'all_users' => 'All Users',
            'tourists' => 'Tourists',
            'villagers' => 'Enterprises',
            'selected_users', 'selected_villagers' => 'Selected Users',
            'location_villagers' => 'Location-Based Enterprises',
            default => $audience,
        })->join(', ');
    }

    protected function casts(): array
    {
        return ['target_audiences' => 'array', 'starts_at' => 'datetime', 'ends_at' => 'datetime', 'expires_at' => 'datetime'];
    }
}
