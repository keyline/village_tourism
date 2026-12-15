<?php

namespace App\Models;

use Database\Factories\AppUpdateSettingFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

#[Fillable(['android_minimum_version', 'ios_minimum_version', 'android_store_url', 'ios_store_url'])]
class AppUpdateSetting extends Model
{
    /** @use HasFactory<AppUpdateSettingFactory> */
    use HasFactory;

    protected $attributes = ['revision' => 0];

    protected function casts(): array
    {
        return ['revision' => 'integer'];
    }
}
