<?php

namespace App\Models;

use Database\Factories\CategoryFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Attributes\Scope;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\SoftDeletes;

#[Fillable(['name', 'listing_types'])]
class Category extends Model
{
    public const LISTING_TYPES = [
        'Event' => ['event'], 'Product' => ['product'],
        'Service' => ['service'], 'Accommodation' => ['accommodation'],
    ];

    public const LISTING_NAMES = ['Event', 'Product', 'Service', 'Accommodation'];

    /** @use HasFactory<CategoryFactory> */
    use HasFactory, SoftDeletes;

    /** @return array<string, string> */
    protected function casts(): array
    {
        return ['listing_types' => 'array'];
    }

    /** @return list<string> */
    public function availableListingTypes(): array
    {
        return self::LISTING_TYPES[$this->name] ?? $this->listing_types ?? [];
    }

    public function supportsType(string $type): bool
    {
        return in_array($type, $this->availableListingTypes(), true);
    }

    #[Scope]
    protected function active(Builder $query): void
    {
        $query->where('status', 'active');
    }
}
