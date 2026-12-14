<?php

namespace App\Models;

use Database\Factories\AppContactSettingFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

#[Fillable(['name', 'email', 'phone'])]
class AppContactSetting extends Model
{
    /** @use HasFactory<AppContactSettingFactory> */
    use HasFactory;

    protected $attributes = ['name' => 'SETU team'];
}
