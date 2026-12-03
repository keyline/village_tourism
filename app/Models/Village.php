<?php

namespace App\Models;

use Database\Factories\VillageFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Attributes\Scope;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

#[Fillable(['name', 'district', 'state'])]
class Village extends Model
{
    /** @use HasFactory<VillageFactory> */
    use HasFactory;

    #[Scope]
    protected function active(Builder $query): void
    {
        $query->where('status', 'active');
    }
}
