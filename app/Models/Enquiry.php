<?php

namespace App\Models;

use Database\Factories\EnquiryFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;

#[Fillable(['name', 'phone', 'message'])]
class Enquiry extends Model
{
    /** @use HasFactory<EnquiryFactory> */
    use HasFactory;

    public function tourist(): BelongsTo
    {
        return $this->belongsTo(TouristProfile::class, 'tourist_profile_id');
    }

    public function recipients(): BelongsToMany
    {
        return $this->belongsToMany(VillagerProfile::class);
    }

    public function responder(): BelongsTo
    {
        return $this->belongsTo(User::class, 'replied_by');
    }

    protected function casts(): array
    {
        return ['replied_by' => 'integer', 'replied_at' => 'datetime'];
    }
}
