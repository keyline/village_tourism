<?php

namespace Tests\Feature;

use App\Events\VillagerRegistrationReviewed;
use App\Models\User;
use App\Models\VillagerProfile;
use App\Services\AdminToken;
use Illuminate\Foundation\Testing\DatabaseTruncation;
use Illuminate\Foundation\Testing\RefreshDatabaseState;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Event;
use Tests\TestCase;

class VillagerReviewEventTest extends TestCase
{
    use DatabaseTruncation;

    protected function setUp(): void
    {
        RefreshDatabaseState::$migrated = false;

        parent::setUp();
    }

    public function test_review_event_fires_only_after_commit_and_only_for_successful_decisions(): void
    {
        config()->set('admin.jwt_key', bin2hex(random_bytes(32)));
        $admin = User::factory()->create(['role' => 'super_admin', 'is_active' => true]);
        $this->withCookie('admin_token', app(AdminToken::class)->issue($admin));
        $approved = VillagerProfile::factory()->create();
        $rejected = VillagerProfile::factory()->create();
        $events = [];
        Event::listen(VillagerRegistrationReviewed::class, function (VillagerRegistrationReviewed $event) use (&$events): void {
            $events[] = $event;
        });

        DB::beginTransaction();
        $this->post(route('admin.villagers.approve', $approved), ['submission_version' => $approved->fresh()->submission_version])->assertRedirect();
        $this->assertCount(0, $events);
        DB::commit();

        $this->assertCount(1, $events);
        $this->assertSame($approved->id, $events[0]->registrationId);
        $this->assertSame($admin->id, $events[0]->reviewerId);
        $this->assertSame('approved', $events[0]->decision);

        $this->post(route('admin.villagers.approve', $approved), ['submission_version' => $approved->fresh()->submission_version])->assertStatus(409);
        $this->assertCount(1, $events);

        DB::beginTransaction();
        $this->post(route('admin.villagers.reject', $rejected), ['submission_version' => $rejected->fresh()->submission_version, 'rejection_reason' => 'Incomplete'])->assertRedirect();
        $this->assertCount(1, $events);
        DB::rollBack();

        $this->assertCount(1, $events);
        $this->assertSame('pending', $rejected->fresh()->approval_status);

        $this->post(route('admin.villagers.reject', $rejected), ['submission_version' => $rejected->fresh()->submission_version])->assertRedirect();
        $this->assertCount(2, $events);
        $this->assertSame('rejected', $events[1]->decision);
        $this->assertSame($admin->id, $events[1]->reviewerId);
    }
}
