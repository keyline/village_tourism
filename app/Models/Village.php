<?php

namespace App\Models;

use Database\Factories\VillageFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Attributes\Scope;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;

#[Fillable(['name', 'district', 'state', 'state_id', 'district_id', 'taluka_id', 'location_type', 'headquarter_id', 'hq_distance_km', 'latitude', 'longitude', 'community_id', 'community', 'short_description', 'description'])]
class Village extends Model
{
    /** @use HasFactory<VillageFactory> */
    use HasFactory;

    public function stateRecord(): BelongsTo
    {
        return $this->belongsTo(State::class, 'state_id');
    }

    public function districtRecord(): BelongsTo
    {
        return $this->belongsTo(District::class, 'district_id');
    }

    public function taluka(): BelongsTo
    {
        return $this->belongsTo(Taluka::class);
    }

    public function headquarter(): BelongsTo
    {
        return $this->belongsTo(Headquarter::class);
    }

    public function communityRecord(): BelongsTo
    {
        return $this->belongsTo(Community::class, 'community_id');
    }

    public function airports(): BelongsToMany
    {
        return $this->belongsToMany(Airport::class);
    }

    public function railStations(): BelongsToMany
    {
        return $this->belongsToMany(RailStation::class);
    }

    #[Scope]
    protected function active(Builder $query): void
    {
        $query->where('status', 'active');
    }
}
