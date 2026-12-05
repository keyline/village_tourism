<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class AttractionPhoto extends Model
{
    protected $fillable = ['path', 'thumbnail_path', 'mime_type', 'description'];
}
