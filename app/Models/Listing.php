<?php

namespace App\Models;

use Database\Factories\ListingFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

#[Fillable(['title', 'description', 'type', 'category_id', 'price', 'price_unit', 'photos', 'event_date', 'event_end_date', 'event_venue'])]
class Listing extends Model
{
    /** @use HasFactory<ListingFactory> */
    use HasFactory;

    public const TYPES = ['event', 'product', 'service', 'accommodation'];

    public const TYPE_LABELS = [
        'event' => 'Events', 'product' => 'Products', 'service' => 'Services', 'accommodation' => 'Stays',
    ];

    public const PRICE_UNITS = [
        'event' => ['person'], 'product' => ['piece', 'set', 'kg'],
        'service' => ['person', 'group', 'session'], 'accommodation' => ['night'],
    ];

    public const SAMPLE_PHOTOS = [
        'assets/images/craft.jpg', 'assets/images/music.jpg', 'assets/images/stay.jpg',
        'assets/images/village.jpg', 'assets/images/nature.jpg', 'assets/images/attraction_puri.webp',
    ];

    /** @return BelongsTo<VillagerProfile, $this> */
    public function owner(): BelongsTo
    {
        return $this->belongsTo(VillagerProfile::class, 'villager_profile_id');
    }

    /** @return BelongsTo<Village, $this> */
    public function village(): BelongsTo
    {
        return $this->belongsTo(Village::class);
    }

    /** @return BelongsTo<Category, $this> */
    public function category(): BelongsTo
    {
        return $this->belongsTo(Category::class)->withTrashed();
    }

    /** @return array<string, string> */
    protected function casts(): array
    {
        return [
            'photos' => 'array', 'price' => 'integer', 'submission_version' => 'integer',
            'event_date' => 'datetime', 'event_end_date' => 'datetime',
            'submitted_at' => 'datetime', 'reviewed_at' => 'datetime',
        ];
    }
}
