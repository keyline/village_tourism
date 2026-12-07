<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;

#[Fillable(['name', 'short_description', 'description', 'types', 'youtube_video_url'])]
class Attraction extends Model
{
    public const TYPES = [
        'Natural Heritage',
        'Cultural Heritage',
        'Museum',
        'Cultural Heritage Area',
        'Historical Heritage',
        'Religious Heritage',
        'Built Heritage',
        'Intangible Cultural Heritage',
        'Living Craft Heritage',
    ];

    public function villages(): BelongsToMany
    {
        return $this->belongsToMany(Village::class);
    }

    public function villagers(): BelongsToMany
    {
        return $this->belongsToMany(VillagerProfile::class);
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
        return ['types' => 'array', 'photo_collected_status' => 'integer', 'reviewed_at' => 'datetime', 'deactivated_at' => 'datetime', 'version' => 'integer'];
    }
}
