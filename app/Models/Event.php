<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;

#[Fillable(['category_id', 'name', 'description', 'types', 'time_mode', 'from_date', 'to_date', 'from_month', 'to_month', 'contact_number', 'email', 'website', 'youtube_video_url'])]
class Event extends Model
{
    public const TYPES = ['Festival', 'Exibit', 'Fair', 'Cultural Event', 'Other'];

    public function category(): BelongsTo
    {
        return $this->belongsTo(Category::class);
    }

    public function villages(): BelongsToMany
    {
        return $this->belongsToMany(Village::class);
    }

    public function villagers(): BelongsToMany
    {
        return $this->belongsToMany(VillagerProfile::class);
    }

    public function photos(): HasMany
    {
        return $this->hasMany(EventPhoto::class)->orderBy('id');
    }

    public function reviewer(): BelongsTo
    {
        return $this->belongsTo(User::class, 'reviewed_by');
    }

    public function timeLabel(): string
    {
        if ($this->time_mode === 'months') {
            $months = [1 => 'January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];

            return $months[$this->from_month].($this->from_month === $this->to_month ? '' : ' – '.$months[$this->to_month]);
        }

        return $this->from_date->format('d M Y').' – '.$this->to_date->format('d M Y');
    }

    protected function casts(): array
    {
        return ['types' => 'array', 'from_date' => 'date', 'to_date' => 'date', 'from_month' => 'integer', 'to_month' => 'integer', 'reviewed_at' => 'datetime', 'deactivated_at' => 'datetime', 'version' => 'integer'];
    }
}
