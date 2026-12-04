<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

class State extends Model
{
    public function districts(): HasMany
    {
        return $this->hasMany(District::class);
    }

    public function talukas(): HasMany
    {
        return $this->hasMany(Taluka::class);
    }
}
