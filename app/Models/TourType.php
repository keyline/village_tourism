<?php

namespace App\Models;

use Database\Factories\TourTypeFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

#[Fillable(['name'])]
class TourType extends Model
{
    /** @use HasFactory<TourTypeFactory> */
    use HasFactory;

    public $timestamps = false;
}
