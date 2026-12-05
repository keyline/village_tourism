<?php

namespace App\Events;

use Illuminate\Contracts\Events\ShouldDispatchAfterCommit;
use Illuminate\Foundation\Events\Dispatchable;

class VillagerRegistrationReviewed implements ShouldDispatchAfterCommit
{
    use Dispatchable;

    /**
     * Create a new event instance.
     */
    public function __construct(
        public readonly int $registrationId,
        public readonly int $reviewerId,
        public readonly string $decision,
    ) {}
}
