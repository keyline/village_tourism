<?php

namespace App\Models;

use Database\Factories\AttractionTypeFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

#[Fillable(['name'])]
class AttractionType extends Model
{
    public const DEFAULT_NAMES = [
        'Natural Heritage', 'Cultural Heritage', 'Museum', 'Cultural Heritage Area',
        'Historical Heritage', 'Religious Heritage', 'Built Heritage',
        'Intangible Cultural Heritage', 'Living Craft Heritage',
    ];

    /** @use HasFactory<AttractionTypeFactory> */
    use HasFactory;

    public $timestamps = false;
}
