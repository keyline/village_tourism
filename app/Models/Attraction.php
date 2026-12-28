<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\SoftDeletes;

#[Fillable(['latitude', 'longitude', 'name', 'short_description', 'description', 'types', 'youtube_video_urls'])]
class Attraction extends Model
{
    use HasListingTypes;
    use SoftDeletes;

    protected $with = ['listingTypes'];

    public function villages(): BelongsToMany
    {
        return $this->belongsToMany(Village::class);
    }

    public function villagers(): BelongsToMany
    {
        return $this->belongsToMany(VillagerProfile::class);
    }

    public function creator(): BelongsTo
    {
        return $this->belongsTo(User::class, 'created_by');
    }

    public function reviewer(): BelongsTo
    {
        return $this->belongsTo(User::class, 'reviewed_by');
    }

    public function photos(): HasMany
    {
        return $this->hasMany(AttractionPhoto::class)->orderBy('id');
    }

    protected function casts(): array
    {
        return ['latitude' => 'decimal:7', 'longitude' => 'decimal:7', 'youtube_video_urls' => 'array', 'types' => 'array', 'photo_collected_status' => 'integer', 'reviewed_at' => 'datetime', 'deactivated_at' => 'datetime', 'version' => 'integer'];
    }
}
