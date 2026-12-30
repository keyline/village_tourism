<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\SoftDeletes;

#[Fillable(['latitude', 'longitude', 'category_id', 'name', 'short_description', 'description', 'types', 'time_mode', 'from_date', 'to_date', 'from_month', 'to_month', 'contact_number', 'email', 'website', 'youtube_video_urls'])]
class Event extends Model
{
    use HasListingTypes;
    use SoftDeletes;

    protected $with = ['listingTypes'];

    public function category(): BelongsTo
    {
        return $this->belongsTo(Category::class);
    }

    public function villages(): BelongsToMany
    {
        return $this->belongsToMany(Village::class);
    }

    public function villagers(): BelongsToMany
    {
        return $this->belongsToMany(VillagerProfile::class);
    }

    public function photos(): HasMany
    {
        return $this->hasMany(EventPhoto::class)->orderBy('id');
    }

    public function creator(): BelongsTo
    {
        return $this->belongsTo(User::class, 'created_by');
    }

    public function reviewer(): BelongsTo
    {
        return $this->belongsTo(User::class, 'reviewed_by');
    }

    public function timeLabel(): string
    {
        if ($this->time_mode === 'months') {
            $months = [1 => 'January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];

            $from = $this->from_month ? $months[$this->from_month] : null;
            $to = $this->to_month ? $months[$this->to_month] : null;

            return $from && $to && $from !== $to ? $from.' – '.$to : ($from ?? $to ?? 'Not set');
        }

        $from = $this->from_date?->format('d M Y');
        $to = $this->to_date?->format('d M Y');

        return $from && $to ? $from.' – '.$to : ($from ?? $to ?? 'Not set');
    }

    protected function casts(): array
    {
        return ['latitude' => 'decimal:7', 'longitude' => 'decimal:7', 'youtube_video_urls' => 'array', 'types' => 'array', 'from_date' => 'date', 'to_date' => 'date', 'from_month' => 'integer', 'to_month' => 'integer', 'reviewed_at' => 'datetime', 'deactivated_at' => 'datetime', 'version' => 'integer'];
    }
}
