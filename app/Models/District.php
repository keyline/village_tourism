<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;

#[Fillable(['state_id', 'name', 'by_road', 'short_description', 'description'])]
class District extends Model
{
    public function state(): BelongsTo
    {
        return $this->belongsTo(State::class);
    }

    public function airports(): BelongsToMany
    {
        return $this->belongsToMany(Airport::class);
    }

    public function railStations(): BelongsToMany
    {
        return $this->belongsToMany(RailStation::class);
    }

    public function headquarters(): BelongsToMany
    {
        return $this->belongsToMany(Headquarter::class);
    }

    public function pins(): HasMany
    {
        return $this->hasMany(DistrictPin::class);
    }

    public function talukas(): HasMany
    {
        return $this->hasMany(Taluka::class);
    }
}
