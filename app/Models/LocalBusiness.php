<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\SoftDeletes;

#[Fillable(['latitude', 'longitude', 'category_id', 'name', 'short_description', 'contact_person', 'contact_number', 'website', 'description', 'youtube_video_urls'])]
class LocalBusiness extends Model
{
    use SoftDeletes;

    public function category(): BelongsTo
    {
        return $this->belongsTo(Category::class);
    }

    public function offeringTypes(): BelongsToMany
    {
        return $this->belongsToMany(OfferingType::class);
    }

    public function productCategories(): BelongsToMany
    {
        return $this->belongsToMany(ProductCategory::class, 'local_business_product_category');
    }

    public function villages(): BelongsToMany
    {
        return $this->belongsToMany(Village::class, 'local_business_village');
    }

    public function villagers(): BelongsToMany
    {
        return $this->belongsToMany(VillagerProfile::class);
    }

    public function photos(): HasMany
    {
        return $this->hasMany(LocalBusinessPhoto::class)->orderBy('id');
    }

    public function creator(): BelongsTo
    {
        return $this->belongsTo(User::class, 'created_by');
    }

    public function reviewer(): BelongsTo
    {
        return $this->belongsTo(User::class, 'reviewed_by');
    }

    protected function casts(): array
    {
        return ['latitude' => 'decimal:7', 'longitude' => 'decimal:7', 'youtube_video_urls' => 'array', 'reviewed_at' => 'datetime', 'deactivated_at' => 'datetime', 'version' => 'integer'];
    }
}
