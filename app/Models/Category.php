<?php

namespace App\Models;

use Database\Factories\CategoryFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Attributes\Scope;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

#[Fillable(['name'])]
class Category extends Model
{
    public const LISTING_NAMES = ['Event', 'Product', 'Service', 'Accommodation'];

    /** @use HasFactory<CategoryFactory> */
    use HasFactory;

    #[Scope]
    protected function active(Builder $query): void
    {
        $query->where('status', 'active');
    }
}
