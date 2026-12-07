<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;

#[Fillable(['name'])]
class OfferingType extends Model
{
    public $timestamps = false;

    public function offerings(): BelongsToMany
    {
        return $this->belongsToMany(Offering::class);
    }
}
