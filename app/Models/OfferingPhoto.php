<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class OfferingPhoto extends Model
{
    protected $fillable = ['path', 'thumbnail_path', 'mime_type', 'description'];
}
