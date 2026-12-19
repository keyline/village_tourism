<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Attributes\Scope;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

#[Fillable(['eyebrow', 'title', 'tagline', 'button_text', 'destination', 'state_id', 'sort_order', 'status', 'image_path'])]
class AppBanner extends Model
{
    use HasFactory;

    public const STATE_NAMES = ['Jharkhand', 'Odisha'];

    public const DESTINATIONS = [
        'villages' => 'Village directory',
        'tours' => 'Tours',
        'attractions' => 'Attractions',
        'events' => 'Events',
        'accommodations' => 'Accommodation',
        'offerings' => 'Offerings',
        'local-businesses' => 'Local businesses',
    ];

    public function stateRecord(): BelongsTo
    {
        return $this->belongsTo(State::class, 'state_id');
    }

    #[Scope]
    protected function forState(Builder $query, ?int $stateId): void
    {
        $query->where(function (Builder $matching) use ($stateId): void {
            $matching->whereNull('state_id');
            if ($stateId !== null) {
                $matching->orWhere('state_id', $stateId);
            }
        });
    }

    #[Scope]
    protected function displayOrder(Builder $query): void
    {
        $query->orderBy('sort_order')
            ->orderByRaw('CASE WHEN state_id IS NULL THEN 1 ELSE 0 END')
            ->orderBy('created_at')->orderBy('id');
    }

    protected function casts(): array
    {
        return ['state_id' => 'integer', 'sort_order' => 'integer', 'version' => 'integer'];
    }
}
