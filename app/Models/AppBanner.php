<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

#[Fillable(['eyebrow', 'title', 'tagline', 'button_text', 'destination', 'sort_order', 'status', 'image_path'])]
class AppBanner extends Model
{
    use HasFactory;

    public const DESTINATIONS = [
        'villages' => 'Village directory',
        'tours' => 'Tours',
        'attractions' => 'Attractions',
        'events' => 'Events',
        'accommodations' => 'Stays',
        'offerings' => 'Offerings',
        'local-businesses' => 'Local businesses',
    ];

    protected function casts(): array
    {
        return ['sort_order' => 'integer', 'version' => 'integer'];
    }
}
