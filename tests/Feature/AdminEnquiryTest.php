<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\District;
use App\Models\Enquiry;
use App\Models\State;
use App\Models\Tour;
use App\Models\User;
use App\Models\Village;
use App\Models\VillagerProfile;
use App\Services\AdminToken;
use App\Services\VillagerSession;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Routing\Middleware\ThrottleRequests;
use Illuminate\Support\Facades\Log;
use Tests\TestCase;

class AdminEnquiryTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        config()->set('admin.jwt_key', bin2hex(random_bytes(32)));
        config()->set('tourist.otp_delivery', 'local');
    }

    private function signIn(): User
    {
        $admin = User::factory()->create(['role' => 'super_admin', 'is_active' => true]);
        $this->withCookie('admin_token', app(AdminToken::class)->issue($admin));

        return $admin;
    }

    public function test_enquiry_titles_and_search_follow_renamed_listings_while_preserving_original_names(): void
    {
        $admin = $this->signIn();
        $state = State::query()->where('name', 'Odisha')->firstOrFail();
        $district = District::query()->create(['state_id' => $state->id, 'name' => 'Koraput']);
        $village = Village::factory()->create(['state_id' => $state->id, 'district_id' => $district->id]);
        $tour = Tour::query()->forceCreate(['name' => 'Renamed craft experience', 'category_id' => Category::factory()->create()->id,
            'short_description' => 'Local crafts', 'description' => 'Meet village artisans.', 'types' => ['Cultural'],
            'status' => 'approved', 'created_by' => $admin->id]);
        $tour->villages()->attach($village->id);
        $enquiry = Enquiry::factory()->create(['content_id' => $tour->id, 'listing_name' => 'Original craft experience']);

        $this->get(route('admin.enquiries.index', ['search' => 'Renamed craft']))->assertOk()
            ->assertSee('Renamed craft experience')
            ->assertViewHas('enquiries', fn ($items): bool => $items->total() === 1);
        $this->get(route('admin.enquiries.index', ['search' => 'Original craft']))->assertOk()
            ->assertSee('Renamed craft experience')
            ->assertViewHas('enquiries', fn ($items): bool => $items->total() === 1);
        $this->get(route('admin.enquiries.show', $enquiry))->assertOk()
            ->assertSee('Renamed craft experience')->assertSee('Enquired as: Original craft experience');
        $tour->delete();
        $this->get(route('admin.enquiries.show', $enquiry))->assertOk()
            ->assertSee('Original craft experience')->assertSee('Listing unavailable')->assertDontSee('Renamed craft experience');
        $this->assertDatabaseHas('enquiries', ['id' => $enquiry->id, 'listing_name' => 'Original craft experience']);
    }

    public function test_guests_and_non_admin_accounts_cannot_read_or_reply_to_enquiries(): void
    {
        $enquiry = Enquiry::factory()->create();
        $this->get(route('admin.enquiries.index'))->assertRedirect(route('admin.login'));
        $this->get(route('admin.enquiries.show', $enquiry))->assertRedirect(route('admin.login'));
        $this->post(route('admin.enquiries.reply', $enquiry), ['message' => 'Not authorised.'])->assertRedirect(route('admin.login'));
        $this->post(route('admin.enquiries.assign', $enquiry), ['villager_ids' => [1]])->assertRedirect(route('admin.login'));
        foreach (['tourist', 'villager'] as $role) {
            $user = User::factory()->create(['role' => $role]);
            $this->withCookie('admin_token', app(AdminToken::class)->issue($user));
            $this->get(route('admin.enquiries.index'))->assertRedirect(route('admin.login'));
            $this->get(route('admin.enquiries.show', $enquiry))->assertRedirect(route('admin.login'));
            $this->post(route('admin.enquiries.reply', $enquiry), ['message' => 'Not authorised.'])->assertRedirect(route('admin.login'));
            $this->post(route('admin.enquiries.assign', $enquiry), ['villager_ids' => [1]])->assertRedirect(route('admin.login'));
        }
        $this->assertDatabaseHas('enquiries', ['id' => $enquiry->id, 'status' => 'pending', 'reply_message' => null]);
    }

    public function test_admin_can_browse_all_enquiries_with_filters_and_pagination(): void
    {
        $admin = $this->signIn();
        Enquiry::factory()->count(16)->create(['listing_name' => 'Tour waiting for a response']);
        $offering = Enquiry::factory()->create(['module' => 'offerings', 'listing_name' => 'Craft workshop', 'name' => 'Mira',
            'status' => 'replied', 'reply_message' => 'Please visit.', 'replied_by' => $admin->id, 'replied_name' => 'SETU team', 'replied_at' => now()]);

        $this->get(route('admin.enquiries.index'))->assertOk()->assertSee('17 enquiries')->assertSee('View / reply')
            ->assertViewHas('enquiries', fn ($enquiries) => $enquiries->count() === 15 && $enquiries->total() === 17);
        $this->get(route('admin.enquiries.index', ['page' => 2]))->assertOk()->assertSee('Craft workshop');
        $this->get(route('admin.enquiries.index', ['search' => 'Mira', 'status' => 'replied', 'module' => 'offerings']))
            ->assertOk()->assertSee('Craft workshop')->assertDontSee('Tour waiting for a response')
            ->assertViewHas('enquiries', fn ($enquiries) => $enquiries->total() === 1 && $enquiries->first()->id === $offering->id);
        $this->get(route('admin.enquiries.index', ['status' => 'invalid', 'module' => 'users', 'page' => -1]))
            ->assertSessionHasErrors(['status', 'module', 'page']);
    }

    public function test_admin_can_filter_and_reply_to_event_enquiries(): void
    {
        $admin = $this->signIn();
        $event = Enquiry::factory()->create(['module' => 'events', 'listing_name' => 'Village festival enquiry']);
        Enquiry::factory()->create(['module' => 'tours', 'listing_name' => 'Unrelated tour enquiry']);
        $this->get(route('admin.enquiries.index', ['module' => 'events']))->assertOk()
            ->assertSee('Village festival enquiry')->assertSee('Events')->assertDontSee('Unrelated tour enquiry');
        $this->post(route('admin.enquiries.reply', $event), ['message' => 'Please arrive at the village square at 10 am.'])
            ->assertRedirect(route('admin.enquiries.show', $event));
        $this->assertDatabaseHas('enquiries', ['id' => $event->id, 'module' => 'events', 'status' => 'replied',
            'replied_by' => $admin->id, 'replied_name' => 'SETU team']);
    }

    public function test_admin_reply_is_audited_and_visible_to_the_tourist_as_setu_team(): void
    {
        $this->freezeTime();
        $enquiry = Enquiry::factory()->create(['name' => '<img src=x onerror=alert(1)>', 'message' => '<script>request()</script>']);
        $admin = $this->signIn();
        $reply = '<script>response()</script> We can help arrange your visit.';
        Log::spy();

        $this->get(route('admin.enquiries.show', $enquiry))->assertOk()->assertSee('Reply as SETU team')
            ->assertDontSee('<script>request()</script>', false)->assertSee(e($enquiry->message), false);
        $this->post(route('admin.enquiries.reply', $enquiry), ['message' => $reply])->assertRedirect(route('admin.enquiries.show', $enquiry))
            ->assertSessionHasNoErrors();
        $this->assertDatabaseHas('enquiries', ['id' => $enquiry->id, 'status' => 'replied', 'reply_message' => $reply,
            'replied_by' => $admin->id, 'replied_name' => 'SETU team', 'replied_at' => now()->toDateTimeString()]);
        Log::shouldHaveReceived('info')->once()->with('Enquiry replied.', ['enquiry_id' => $enquiry->id, 'responder_id' => $admin->id, 'responder_role' => 'super_admin']);
        $this->get(route('admin.enquiries.show', $enquiry))->assertOk()->assertSee('Saved reply')->assertSee($admin->name)
            ->assertSee(e($reply), false)->assertDontSee($reply, false)->assertDontSee('name="message"', false);

        $challenge = $this->postJson('/api/v1/tourist/otp', ['email' => $enquiry->tourist->user->email])->assertOk()->json('data');
        $token = $this->postJson('/api/v1/tourist/otp/verify', ['challenge_id' => $challenge['challenge_id'], 'code' => $challenge['local_code']])->assertOk()->json('data.token');
        $this->withToken($token)->getJson('/api/v1/tourist/enquiries/'.$enquiry->id)->assertOk()
            ->assertJsonPath('data.reply.name', 'SETU team')->assertJsonPath('data.reply.message', $reply)
            ->assertJsonMissingPath('data.replied_by')->assertJsonMissingPath('data.responder');
    }

    public function test_admin_and_host_cannot_overwrite_each_others_reply_and_admin_retries_are_safe(): void
    {
        $this->freezeTime();
        $host = VillagerProfile::factory()->create(['approval_status' => 'approved']);
        $hostToken = app(VillagerSession::class)->issue($host->phone);
        $first = Enquiry::factory()->create();
        $first->recipients()->attach($host->id);
        $admin = $this->signIn();
        $this->post(route('admin.enquiries.reply', $first), ['message' => 'SETU has answered.'])->assertRedirect();
        $repliedAt = $first->fresh()->replied_at->toIso8601String();
        $this->travel(1)->minutes();
        $this->post(route('admin.enquiries.reply', $first), ['message' => 'SETU has answered.'])->assertRedirect();
        $this->post(route('admin.enquiries.reply', $first), ['message' => 'Attempt to replace.'])->assertRedirect(route('admin.enquiries.show', $first));
        $this->assertSame($repliedAt, $first->fresh()->replied_at->toIso8601String());
        $this->withToken($hostToken)->postJson('/api/v1/villager/enquiries/'.$first->id.'/reply', ['message' => 'Host response.'])->assertConflict();
        $second = Enquiry::factory()->create();
        $second->recipients()->attach($host->id);
        $this->postJson('/api/v1/villager/enquiries/'.$second->id.'/reply', ['message' => 'Host has answered.'])->assertOk();
        $this->post(route('admin.enquiries.reply', $second), ['message' => 'Attempt to replace host.'])->assertRedirect(route('admin.enquiries.show', $second));
        $this->assertDatabaseHas('enquiries', ['id' => $first->id, 'reply_message' => 'SETU has answered.', 'replied_by' => $admin->id]);
        $this->assertDatabaseHas('enquiries', ['id' => $second->id, 'reply_message' => 'Host has answered.', 'replied_by' => $host->user_id]);
    }

    public function test_invalid_or_forged_replies_and_deactivated_admin_sessions_cannot_change_enquiries(): void
    {
        $enquiry = Enquiry::factory()->create();
        $admin = $this->signIn();
        $path = route('admin.enquiries.reply', $enquiry);
        foreach ([[], ['message' => '   '], ['message' => str_repeat('a', 2001)], ['message' => ['invalid']]] as $invalid) {
            $this->post($path, $invalid)->assertSessionHasErrors('message');
        }
        $this->post($path, ['message' => 'A response.', 'replied_by' => 1, 'status' => 'replied'])->assertUnprocessable();
        $admin->forceFill(['is_active' => false])->save();
        $this->post($path, ['message' => 'A response.'])->assertRedirect(route('admin.login'));
        $this->assertDatabaseHas('enquiries', ['id' => $enquiry->id, 'status' => 'pending', 'reply_message' => null]);
    }

    public function test_admin_can_assign_only_pending_unassigned_enquiries_to_eligible_local_villagers(): void
    {
        $this->withoutMiddleware(ThrottleRequests::class);
        $admin = $this->signIn();
        $host = VillagerProfile::factory()->create(['approval_status' => 'approved']);
        $village = $host->village;
        $state = State::query()->where('name', 'Odisha')->firstOrFail();
        $district = District::query()->firstOrCreate(['state_id' => $state->id, 'name' => 'Koraput']);
        $village->forceFill(['state_id' => $state->id, 'district_id' => $district->id])->save();
        $tour = new Tour;
        $tour->fill(['short_description' => 'Village trail', 'name' => 'Assignment trail', 'description' => 'Visit the village', 'types' => ['Cultural'], 'category_id' => Category::factory()->create()->id]);
        $tour->forceFill(['status' => 'approved', 'created_by' => $admin->id])->save();
        $tour->villages()->attach($village);
        $enquiry = Enquiry::factory()->create(['module' => 'tours', 'content_id' => $tour->id]);
        $pending = VillagerProfile::factory()->create(['village_id' => $village->id, 'approval_status' => 'pending']);
        $inactive = VillagerProfile::factory()->create(['village_id' => $village->id, 'approval_status' => 'approved']);
        $inactive->user->forceFill(['is_active' => false])->save();
        $otherVillage = VillagerProfile::factory()->create(['approval_status' => 'approved']);
        $deleted = VillagerProfile::factory()->create(['village_id' => $village->id, 'approval_status' => 'approved']);
        $deleted->delete();
        $secondary = VillagerProfile::factory()->create(['approval_status' => 'approved']);
        $secondary->villages()->attach($village);
        $path = route('admin.enquiries.assign', $enquiry);
        $this->get(route('admin.enquiries.index', ['status' => 'needs_assignment']))->assertOk()->assertSee('Needs assignment');
        $this->get(route('admin.enquiries.show', $enquiry))->assertOk()->assertSee($host->user->name)
            ->assertSee($secondary->user->name)->assertDontSee($pending->user->name)->assertDontSee($inactive->user->name);
        foreach ([$pending, $inactive, $otherVillage, $deleted] as $invalid) {
            $this->post($path, ['villager_ids' => [$invalid->id]])->assertSessionHasErrors('villager_ids');
        }
        $this->post($path, ['villager_ids' => []])->assertSessionHasErrors(['villager_ids' => 'The enterprises field is required.']);
        $this->post($path, ['villager_ids' => [$host->id, $host->id]])->assertSessionHasErrors(['villager_ids.0' => 'The enterprise field has a duplicate value.']);
        $this->post($path, ['villager_ids' => [$host->id], 'status' => 'replied'])->assertUnprocessable();
        $this->assertDatabaseCount('enquiry_villager_profile', 0);
        $this->post($path, ['villager_ids' => [$host->id, $secondary->id]])->assertRedirect()->assertSessionHasNoErrors();
        $this->assertCount(2, $enquiry->fresh()->recipients);
        $this->assertDatabaseCount('notifications', 2);
        $this->withToken(app(VillagerSession::class)->issue($host->phone))->getJson('/api/v1/villager/enquiries/'.$enquiry->id)->assertOk();
        $this->get(route('admin.enquiries.index', ['status' => 'needs_assignment']))->assertOk()->assertViewHas('enquiries', fn ($items) => $items->total() === 0);
        $this->post($path, ['villager_ids' => [$host->id]])->assertRedirect()->assertSessionHas('status');
        $this->assertCount(2, $enquiry->fresh()->recipients);
        $answered = Enquiry::factory()->create(['module' => 'tours', 'content_id' => $tour->id, 'status' => 'replied']);
        $this->post(route('admin.enquiries.assign', $answered), ['villager_ids' => [$host->id]])->assertRedirect();
        $this->assertCount(0, $answered->fresh()->recipients);
        $unavailable = Enquiry::factory()->create(['module' => 'tours', 'content_id' => $tour->id]);
        $tour->forceFill(['status' => 'deactivated'])->save();
        $this->post(route('admin.enquiries.assign', $unavailable), ['villager_ids' => [$host->id]])->assertNotFound();
        $this->withCookie('admin_token', 'invalid')->post($path, ['villager_ids' => [$host->id]])->assertRedirect(route('admin.login'));
    }

    public function test_admin_reply_requests_are_throttled_without_duplicate_writes(): void
    {
        $enquiry = Enquiry::factory()->create();
        $this->signIn();
        for ($reply = 0; $reply < 10; $reply++) {
            $this->post(route('admin.enquiries.reply', $enquiry), ['message' => 'A saved response.'])->assertRedirect();
        }
        $this->post(route('admin.enquiries.reply', $enquiry), ['message' => 'A saved response.'])->assertTooManyRequests();
        $this->assertDatabaseCount('enquiries', 1);
    }
}
