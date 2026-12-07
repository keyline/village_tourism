<?php

namespace App\Models;

use Database\Factories\EventTypeFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

#[Fillable(['name'])]
class EventType extends Model
{
    public const DEFAULT_NAMES = ['Festival', 'Exibit', 'Fair', 'Cultural Event', 'Other'];

    /** @use HasFactory<EventTypeFactory> */
    use HasFactory;

    public $timestamps = false;
}
