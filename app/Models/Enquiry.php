<?php

namespace App\Models;

use App\Services\ContentModules;
use App\Services\TouristCatalog;
use Database\Factories\EnquiryFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\MorphTo;

#[Fillable(['name', 'phone', 'message'])]
class Enquiry extends Model
{
    /** @use HasFactory<EnquiryFactory> */
    use HasFactory;

    public function listing(): MorphTo
    {
        $constraints = [];
        foreach (ContentModules::MODELS as $module => $class) {
            $constraints[$class] = fn (Builder $query) => $query
                ->mergeConstraintsFrom(app(TouristCatalog::class)->query($module))
                ->without('listingTypes')->select(['id', 'name']);
        }

        return $this->morphTo(__FUNCTION__, 'module', 'content_id')->constrain($constraints);
    }

    public function currentListingName(): ?string
    {
        return $this->relationLoaded('listing') ? $this->getRelation('listing')?->name : null;
    }

    public function displayListingName(): string
    {
        return $this->currentListingName() ?? $this->listing_name;
    }

    public function tourist(): BelongsTo
    {
        return $this->belongsTo(TouristProfile::class, 'tourist_profile_id');
    }

    public function recipients(): BelongsToMany
    {
        return $this->belongsToMany(VillagerProfile::class);
    }

    public function responder(): BelongsTo
    {
        return $this->belongsTo(User::class, 'replied_by');
    }

    protected function casts(): array
    {
        return ['replied_by' => 'integer', 'replied_at' => 'datetime'];
    }
}
