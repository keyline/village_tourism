<?php

namespace App\Models;

use Database\Factories\VillagerProfileFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\SoftDeletes;

#[Fillable(['user_id', 'state_id', 'district_id', 'village_id', 'address', 'phone'])]
class VillagerProfile extends Model
{
    public const VILLAGER_TYPES = ['Guide Tour Agency', 'Others'];

    public const GUIDE_TYPES = [
        'Kotpad handloom guide / artisan contact',
        'Bhatra folk music and dance guide / practitioner contact',
        'Paraja',
        'Kandha',
        'Durua',
    ];

    /** @use HasFactory<VillagerProfileFactory> */
    use HasFactory, SoftDeletes;

    /** @return BelongsTo<User, $this> */
    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    /** @return BelongsTo<State, $this> */
    public function stateRecord(): BelongsTo
    {
        return $this->belongsTo(State::class, 'state_id');
    }

    /** @return BelongsTo<District, $this> */
    public function districtRecord(): BelongsTo
    {
        return $this->belongsTo(District::class, 'district_id');
    }

    /** @return BelongsTo<Village, $this> */
    public function village(): BelongsTo
    {
        return $this->belongsTo(Village::class);
    }

    /** @return BelongsToMany<Village, $this> */
    public function villages(): BelongsToMany
    {
        return $this->belongsToMany(Village::class, 'village_villager_profile');
    }

    /** @return BelongsTo<User, $this> */
    public function reviewer(): BelongsTo
    {
        return $this->belongsTo(User::class, 'reviewed_by');
    }

    /** @return array<string, string> */
    protected function casts(): array
    {
        return ['submitted_at' => 'datetime', 'reviewed_at' => 'datetime', 'submission_version' => 'integer'];
    }
}
