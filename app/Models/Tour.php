<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;

#[Fillable(['category_id', 'name', 'short_description', 'description', 'types', 'latitude', 'longitude', 'youtube_video_url'])]
class Tour extends Model
{
    public const TYPES = ['Cultural', 'Natural', 'Craft'];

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

    public function communities(): BelongsToMany
    {
        return $this->belongsToMany(Community::class);
    }

    public function reviewer(): BelongsTo
    {
        return $this->belongsTo(User::class, 'reviewed_by');
    }

    public function photos(): HasMany
    {
        return $this->hasMany(TourPhoto::class)->orderBy('id');
    }

    protected function casts(): array
    {
        return ['types' => 'array', 'reviewed_at' => 'datetime', 'deactivated_at' => 'datetime', 'version' => 'integer'];
    }
}
