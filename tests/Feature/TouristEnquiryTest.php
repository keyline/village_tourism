<?php

namespace Tests\Feature;

use App\Http\Resources\EnquiryResource;
use App\Models\AccommodationType;
use App\Models\Category;
use App\Models\District;
use App\Models\Enquiry;
use App\Models\State;
use App\Models\Taluka;
use App\Models\User;
use App\Models\Village;
use App\Models\VillagerProfile;
use App\Services\ContentModules;
use App\Services\VillagerSession;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

class TouristEnquiryTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        config()->set('tourist.otp_delivery', 'local');
        config()->set('admin.jwt_key', bin2hex(random_bytes(32)));
    }

    /** @return array{string, int} */
    private function tourist(string $email = 'traveller@example.test'): array
    {
        $challenge = $this->postJson('/api/v1/tourist/otp', ['email' => $email])->assertOk()->json('data');
        $token = $this->postJson('/api/v1/tourist/otp/verify', ['challenge_id' => $challenge['challenge_id'], 'code' => $challenge['local_code']])->assertOk()->json('data.token');
        $id = DB::table('tourist_profiles')->where('user_id', User::query()->where('email', strtolower(trim($email)))->value('id'))->value('id');

        return [$token, $id];
    }

    private function host(): VillagerProfile
    {
        $state = State::query()->where('name', 'Odisha')->firstOrFail();
        $district = District::query()->firstOrCreate(['state_id' => $state->id, 'name' => 'Koraput']);
        $village = Village::factory()->create(['state_id' => $state->id, 'district_id' => $district->id, 'state' => 'Odisha', 'district' => 'Koraput']);

        return VillagerProfile::factory()->create(['village_id' => $village->id, 'approval_status' => 'approved']);
    }

    private function listing(string $module, VillagerProfile $host, ?User $creator = null): Model
    {
        $class = ContentModules::MODELS[$module];
        $data = ['name' => 'Village craft trail'];
        if ($module !== 'attractions') {
            $data['category_id'] = Category::factory()->create()->id;
        }
        if ($module !== 'accommodations') {
            $data['description'] = 'Discover village heritage and meet local makers.';
        }
        if (in_array($module, ['tours', 'attractions'], true)) {
            $data['short_description'] = 'Meet local makers';
        }
        if (in_array($module, ['tours', 'attractions', 'events'], true)) {
            $data['types'] = ['Cultural'];
        }
        if ($module === 'events') {
            $data += ['time_mode' => 'dates', 'from_date' => '2027-02-01', 'to_date' => '2027-02-02'];
        }
        if ($module === 'accommodations') {
            $village = $host->village;
            $data += ['accommodation_type_id' => AccommodationType::query()->firstOrCreate(['name' => 'Homestay'])->id,
                'taluka_id' => Taluka::query()->firstOrCreate(['name' => 'Jeypore', 'state_id' => $village->state_id, 'district_id' => $village->district_id])->id];
        }
        if ($module === 'offerings') {
            $data['location_text'] = 'Village workshop';
        }
        if ($module === 'local-businesses') {
            $data += ['contact_person' => 'Artisan', 'contact_number' => '9876543210'];
        }
        $record = new $class;
        $record->fill($data);
        $record->forceFill(['status' => 'approved', 'created_by' => $creator?->id ?? $host->user_id])->save();
        $record->villages()->attach($host->village_id);
        $record->villagers()->attach($host->id);

        return $record;
    }

    #[DataProvider('modules')]
    public function test_renamed_listing_titles_are_current_for_tourists_and_hosts_without_rewriting_history(string $module): void
    {
        $host = $this->host();
        $record = $this->listing($module, $host);
        [$token, $profile] = $this->tourist();
        $enquiry = Enquiry::factory()->create(['tourist_profile_id' => $profile, 'module' => $module, 'content_id' => $record->id]);
        $enquiry->recipients()->attach($host->id);
        $record->update(['name' => 'Renamed village experience']);

        $this->withToken($token)->getJson('/api/v1/tourist/enquiries')->assertOk()
            ->assertJsonPath('data.0.listing.name', 'Village craft trail')
            ->assertJsonPath('data.0.listing.current_name', 'Renamed village experience')
            ->assertJsonPath('data.0.listing.display_name', 'Renamed village experience')
            ->assertJsonPath('data.0.listing.available', true);
        $this->getJson('/api/v1/tourist/enquiries/'.$enquiry->id)->assertOk()
            ->assertJsonPath('data.listing.display_name', 'Renamed village experience');
        $this->withToken(app(VillagerSession::class)->issue($host->phone))
            ->getJson('/api/v1/villager/enquiries')->assertOk()
            ->assertJsonPath('data.0.listing.display_name', 'Renamed village experience');
        $this->getJson('/api/v1/villager/enquiries/'.$enquiry->id)->assertOk()
            ->assertJsonPath('data.listing.display_name', 'Renamed village experience');
        $this->postJson('/api/v1/villager/enquiries/'.$enquiry->id.'/reply', ['message' => 'Please visit the village information desk.'])
            ->assertOk()->assertJsonPath('data.listing.display_name', 'Renamed village experience');
        $this->assertDatabaseHas('enquiries', ['id' => $enquiry->id, 'listing_name' => 'Village craft trail', 'status' => 'replied']);
    }

    #[DataProvider('modules')]
    public function test_unpublished_listing_names_are_hidden_and_enquiry_snapshots_remain_readable(string $module): void
    {
        $host = $this->host();
        $record = $this->listing($module, $host);
        [$token, $profile] = $this->tourist();
        $enquiry = Enquiry::factory()->create(['tourist_profile_id' => $profile, 'module' => $module, 'content_id' => $record->id]);
        $record->forceFill(['name' => 'Private unpublished title', 'status' => 'pending'])->save();

        $this->withToken($token)->getJson('/api/v1/tourist/enquiries')->assertOk()
            ->assertJsonPath('data.0.listing.current_name', null)
            ->assertJsonPath('data.0.listing.display_name', 'Village craft trail')
            ->assertJsonPath('data.0.listing.available', false)
            ->assertDontSee('Private unpublished title');
        $this->getJson('/api/v1/tourist/enquiries/'.$enquiry->id)->assertOk()
            ->assertJsonPath('data.listing.name', 'Village craft trail')
            ->assertJsonPath('data.listing.available', false)->assertDontSee('Private unpublished title');
    }

    /** @return array<string, array{string}> */
    public static function unavailableListings(): array
    {
        return array_combine(
            ['deapproved', 'deactivated', 'deleted', 'removed', 'village', 'state', 'district'],
            array_map(fn (string $reason): array => [$reason], ['deapproved', 'deactivated', 'deleted', 'removed', 'village', 'state', 'district']),
        );
    }

    #[DataProvider('unavailableListings')]
    public function test_unavailable_listings_fall_back_to_saved_names(string $reason): void
    {
        $host = $this->host();
        $record = $this->listing('tours', $host);
        [$token, $profile] = $this->tourist();
        $enquiry = Enquiry::factory()->create(['tourist_profile_id' => $profile, 'content_id' => $record->id]);
        $record->update(['name' => 'Unavailable new title']);
        match ($reason) {
            'deleted' => $record->delete(),
            'removed' => $record->forceDelete(),
            'village' => $host->village->forceFill(['status' => 'retired'])->save(),
            'state' => State::query()->whereKey($host->village->state_id)->update(['status' => 'disabled']),
            'district' => District::query()->whereKey($host->village->district_id)->update(['status' => 'disabled']),
            default => $record->forceFill(['status' => $reason])->save(),
        };

        $this->withToken($token)->getJson('/api/v1/tourist/enquiries/'.$enquiry->id)->assertOk()
            ->assertJsonPath('data.listing.current_name', null)
            ->assertJsonPath('data.listing.display_name', 'Village craft trail')
            ->assertJsonPath('data.listing.available', false)->assertDontSee('Unavailable new title');
        $this->assertDatabaseHas('enquiries', ['id' => $enquiry->id, 'listing_name' => 'Village craft trail']);
    }

    public function test_enquiry_listing_titles_are_loaded_in_one_query_per_module(): void
    {
        $record = $this->listing('tours', $this->host());
        Enquiry::factory()->count(10)->create(['content_id' => $record->id]);
        DB::enableQueryLog();
        DB::flushQueryLog();
        try {
            $items = Enquiry::query()->with('listing')->get();
            $data = EnquiryResource::collection($items)->resolve();
            $this->assertCount(10, $data);
            $this->assertSame('Village craft trail', $data[0]['listing']['current_name']);
            $this->assertCount(2, DB::getQueryLog());
        } finally {
            DB::disableQueryLog();
        }
    }

    /** @return array{name: string, phone: string, message: string, request_key: string} */
    private function details(): array
    {
        return ['name' => 'Mira', 'phone' => '9876543210', 'message' => 'Could you share availability and more details?', 'request_key' => str_repeat('a', 32)];
    }

    /** @return array<string, array{string}> */
    public static function modules(): array
    {
        return array_combine(['tours', 'attractions', 'events', 'accommodations', 'offerings', 'local-businesses'], array_map(fn ($module): array => [$module], ['tours', 'attractions', 'events', 'accommodations', 'offerings', 'local-businesses']));
    }

    #[DataProvider('modules')]
    public function test_enquiry_is_saved_and_visible_only_to_the_tourist_and_creator_for_each_module(string $module): void
    {
        $host = $this->host();
        $record = $this->listing($module, $host);
        $other = $this->host();
        $record->villagers()->attach($other->id);
        [$token, $profile] = $this->tourist(' Traveller@Example.test ');
        $created = $this->withToken($token)->postJson('/api/v1/tourist/listings/'.$module.'/'.$record->id.'/enquiries', $this->details())
            ->assertCreated()->assertJsonPath('data.email', 'traveller@example.test')->assertJsonPath('data.status', 'pending')
            ->assertJsonPath('data.listing.module', $module)->assertJsonPath('data.listing.name', 'Village craft trail')
            ->assertJsonMissingPath('data.tourist_profile_id')->assertJsonMissingPath('data.request_key')->assertJsonMissingPath('data.recipients');
        $id = $created->json('data.id');
        $this->assertDatabaseHas('enquiries', ['id' => $id, 'tourist_profile_id' => $profile, 'content_id' => $record->id, 'module' => $module, 'message' => $this->details()['message']]);
        $this->assertDatabaseHas('enquiry_villager_profile', ['enquiry_id' => $id, 'villager_profile_id' => $host->id]);
        $this->assertDatabaseMissing('enquiry_villager_profile', ['enquiry_id' => $id, 'villager_profile_id' => $other->id]);
        $this->getJson('/api/v1/tourist/enquiries')->assertOk()->assertJsonPath('meta.total', 1)->assertJsonPath('data.0.id', $id);
        $this->getJson('/api/v1/tourist/enquiries/'.$id)->assertOk()->assertJsonPath('data.message', $this->details()['message']);
        $this->withToken(app(VillagerSession::class)->issue($host->phone))->getJson('/api/v1/villager/enquiries')->assertOk()->assertJsonPath('data.0.id', $id);
        $this->getJson('/api/v1/villager/enquiries/'.$id)->assertOk()->assertJsonPath('data.name', 'Mira');
        $this->withToken(app(VillagerSession::class)->issue($other->phone))->getJson('/api/v1/villager/enquiries/'.$id)->assertNotFound();
        $this->getJson('/api/v1/villager/enquiries')->assertOk()->assertJsonCount(0, 'data');
    }

    public function test_admin_listings_deliver_only_to_linked_active_approved_villagers(): void
    {
        $host = $this->host();
        $second = $this->host();
        $pending = $this->host();
        $pending->forceFill(['approval_status' => 'pending'])->save();
        $inactive = $this->host();
        $inactive->user->forceFill(['is_active' => false])->save();
        $unlinked = $this->host();
        $admin = User::factory()->create(['role' => 'super_admin']);
        $record = $this->listing('tours', $host, $admin);
        $record->villagers()->attach([$second->id, $pending->id, $inactive->id]);
        $this->getJson('/api/v1/tourist/listings/tours/'.$record->id)->assertOk()->assertJsonPath('data.can_enquire', true)->assertJsonMissingPath('data.villagers');
        [$token] = $this->tourist();
        $id = $this->withToken($token)->postJson('/api/v1/tourist/listings/tours/'.$record->id.'/enquiries', $this->details())->assertCreated()->json('data.id');
        $this->assertDatabaseCount('enquiry_villager_profile', 2);
        $this->withToken(app(VillagerSession::class)->issue($second->phone))->getJson('/api/v1/villager/enquiries/'.$id)->assertOk();
        $this->withToken(app(VillagerSession::class)->issue($unlinked->phone))->getJson('/api/v1/villager/enquiries/'.$id)->assertNotFound();
        $this->withToken(app(VillagerSession::class)->issue($pending->phone))->getJson('/api/v1/villager/enquiries')->assertForbidden();
        $host->user->forceFill(['is_active' => false])->save();
        $this->withToken(app(VillagerSession::class)->issue($host->phone))->getJson('/api/v1/villager/enquiries/'.$id)->assertForbidden();
    }

    public function test_missing_expired_wrong_role_and_other_tourist_sessions_cannot_read_private_enquiries(): void
    {
        $host = $this->host();
        $record = $this->listing('tours', $host);
        $path = '/api/v1/tourist/listings/tours/'.$record->id.'/enquiries';
        $this->postJson($path, $this->details())->assertUnauthorized();
        $this->getJson('/api/v1/tourist/enquiries')->assertUnauthorized();
        $this->getJson('/api/v1/villager/enquiries')->assertUnauthorized();
        [$token] = $this->tourist();
        $id = $this->withToken($token)->postJson($path, $this->details())->assertCreated()->json('data.id');
        $this->getJson('/api/v1/villager/enquiries')->assertUnauthorized();
        [$other] = $this->tourist('another@example.test');
        $this->withToken($other)->getJson('/api/v1/tourist/enquiries/'.$id)->assertNotFound();
        $this->getJson('/api/v1/tourist/enquiries')->assertOk()->assertJsonCount(0, 'data');
        DB::table('tourist_sessions')->where('token_hash', hash('sha256', $token))->update(['expires_at' => now()->subMinute()]);
        $this->withToken($token)->getJson('/api/v1/tourist/enquiries/'.$id)->assertUnauthorized();
        $this->postJson($path, $this->details())->assertUnauthorized();
        $this->assertDatabaseCount('enquiries', 1);
    }

    public function test_validation_rejects_forged_identity_and_invalid_contact_message_and_request_key(): void
    {
        $host = $this->host();
        $record = $this->listing('tours', $host);
        [$token] = $this->tourist();
        $path = '/api/v1/tourist/listings/tours/'.$record->id.'/enquiries';
        $this->withToken($token)->postJson($path, [])->assertJsonValidationErrors(['name', 'message', 'request_key']);
        $this->postJson($path, ['name' => str_repeat('a', 81), 'message' => 'short', 'phone' => 'bad', 'request_key' => 'invalid'])->assertJsonValidationErrors(['name', 'message', 'phone', 'request_key']);
        $this->postJson($path, [...$this->details(), 'message' => str_repeat('a', 1001), 'phone' => '123'])->assertJsonValidationErrors(['message', 'phone']);
        $this->postJson($path, [...$this->details(), 'email' => 'forged@example.test', 'tourist_profile_id' => 99, 'status' => 'replied'])->assertUnprocessable();
        $this->assertDatabaseCount('enquiries', 0);
        $this->postJson($path, [...$this->details(), 'phone' => ''])->assertCreated()->assertJsonPath('data.phone', '');
    }

    public function test_unavailable_listings_are_rejected_and_ineligible_hosts_fall_back_to_setu(): void
    {
        $host = $this->host();
        $record = $this->listing('tours', $host);
        [$token] = $this->tourist();
        $this->withToken($token);
        $this->postJson('/api/v1/tourist/listings/users/1/enquiries', $this->details())->assertNotFound();
        $path = '/api/v1/tourist/listings/tours/'.$record->id.'/enquiries';
        foreach (['pending', 'deactivated', 'deapproved'] as $status) {
            $record->forceFill(['status' => $status])->save();
            $this->postJson($path, $this->details())->assertNotFound();
        }
        $record->forceFill(['status' => 'approved'])->save();
        $host->forceFill(['approval_status' => 'pending'])->save();
        $this->getJson('/api/v1/tourist/listings/tours/'.$record->id)->assertOk()->assertJsonPath('data.can_enquire', true)->assertJsonPath('data.enquiry_handler', 'setu');
        $this->postJson($path, $this->details())->assertCreated();
        $this->assertDatabaseCount('enquiries', 1);
        $this->assertDatabaseCount('enquiry_villager_profile', 0);
    }

    #[DataProvider('modules')]
    public function test_all_public_listing_types_accept_unassigned_enquiries(string $module): void
    {
        $host = $this->host();
        $admin = User::factory()->create(['role' => 'super_admin']);
        $record = $this->listing($module, $host, $admin);
        $record->villagers()->detach();
        [$token] = $this->tourist();
        $this->getJson('/api/v1/tourist/listings/'.$module.'/'.$record->id)->assertOk()
            ->assertJsonPath('data.can_enquire', true)->assertJsonPath('data.enquiry_handler', 'setu');
        $path = '/api/v1/tourist/listings/'.$module.'/'.$record->id.'/enquiries';
        $id = $this->withToken($token)->postJson($path, $this->details())->assertCreated()->json('data.id');
        $this->postJson($path, $this->details())->assertOk()->assertJsonPath('data.id', $id);
        $this->assertDatabaseCount('enquiries', 1);
        $this->assertDatabaseCount('enquiry_villager_profile', 0);
        $this->assertDatabaseCount('notifications', 0);
    }

    public function test_retry_is_idempotent_and_reusing_a_key_for_different_details_is_rejected(): void
    {
        $host = $this->host();
        $record = $this->listing('tours', $host);
        [$token] = $this->tourist();
        $path = '/api/v1/tourist/listings/tours/'.$record->id.'/enquiries';
        $id = $this->withToken($token)->postJson($path, $this->details())->assertCreated()->json('data.id');
        $this->postJson($path, $this->details())->assertOk()->assertJsonPath('data.id', $id);
        $this->postJson($path, [...$this->details(), 'message' => 'A different request using the same key.'])->assertConflict();
        $this->assertDatabaseCount('enquiries', 1);
        $this->assertDatabaseCount('enquiry_villager_profile', 1);
        [$other] = $this->tourist('another@example.test');
        $this->withToken($other)->postJson($path, $this->details())->assertCreated();
        $this->assertDatabaseCount('enquiries', 2);
    }

    public function test_history_survives_listing_deactivation_and_a_new_authenticated_session(): void
    {
        $host = $this->host();
        $record = $this->listing('tours', $host);
        [$token] = $this->tourist();
        $id = $this->withToken($token)->postJson('/api/v1/tourist/listings/tours/'.$record->id.'/enquiries', $this->details())->assertCreated()->json('data.id');
        $record->forceFill(['name' => 'Changed name', 'status' => 'deactivated'])->save();
        $this->deleteJson('/api/v1/tourist/session')->assertOk();
        $this->getJson('/api/v1/tourist/enquiries/'.$id)->assertUnauthorized();
        $this->travel(61)->seconds();
        [$newToken] = $this->tourist();
        $this->withToken($newToken)->getJson('/api/v1/tourist/enquiries/'.$id)->assertOk()->assertJsonPath('data.listing.name', 'Village craft trail');
        $this->withToken(app(VillagerSession::class)->issue($host->phone))->getJson('/api/v1/villager/enquiries/'.$id)->assertOk();
    }

    public function test_browsing_does_not_consume_login_or_enquiry_limits_and_submission_is_still_throttled(): void
    {
        $this->freezeTime();
        $host = $this->host();
        $record = $this->listing('tours', $host);
        for ($view = 0; $view < 12; $view++) {
            $this->getJson('/api/v1/tourist/listings/tours/'.$record->id)->assertOk();
        }
        [$token] = $this->tourist();
        $path = '/api/v1/tourist/listings/tours/'.$record->id.'/enquiries';
        $this->withToken($token)->postJson($path, $this->details())->assertCreated();
        for ($retry = 0; $retry < 9; $retry++) {
            $this->postJson($path, $this->details())->assertOk();
        }
        $this->postJson($path, $this->details())->assertTooManyRequests();
        $this->assertDatabaseCount('enquiries', 1);
    }

    public function test_inboxes_are_paginated_in_stable_order_without_leaking_other_accounts(): void
    {
        [$token, $profile] = $this->tourist();
        $host = $this->host();
        $records = Enquiry::factory()->count(22)->create(['tourist_profile_id' => $profile]);
        foreach ($records as $record) {
            $record->recipients()->attach($host->id);
        }
        Enquiry::factory()->create();
        $this->withToken($token)->getJson('/api/v1/tourist/enquiries')->assertOk()->assertJsonCount(20, 'data')->assertJsonPath('meta.total', 22)->assertJsonPath('data.0.id', $records->last()->id);
        $this->getJson('/api/v1/tourist/enquiries?page=2')->assertOk()->assertJsonCount(2, 'data');
        $this->getJson('/api/v1/tourist/enquiries?page=-1')->assertJsonValidationErrors('page');
        $this->withToken(app(VillagerSession::class)->issue($host->phone))->getJson('/api/v1/villager/enquiries')->assertOk()->assertJsonPath('meta.total', 22)->assertJsonCount(20, 'data');
        $this->getJson('/api/v1/villager/enquiries?page=2')->assertOk()->assertJsonCount(2, 'data');
    }

    #[DataProvider('modules')]
    public function test_assigned_host_reply_is_saved_and_visible_to_the_tourist_for_each_module(string $module): void
    {
        $this->freezeTime();
        $host = $this->host();
        $host->user->update(['name' => 'Village host']);
        $record = $this->listing($module, $host);
        [$touristToken] = $this->tourist();
        $id = $this->withToken($touristToken)->postJson('/api/v1/tourist/listings/'.$module.'/'.$record->id.'/enquiries', $this->details())
            ->assertCreated()->assertJsonPath('data.reply', null)->json('data.id');
        $record->forceFill(['status' => 'deactivated'])->save();
        $hostToken = app(VillagerSession::class)->issue($host->phone);

        $this->withToken($hostToken)->postJson('/api/v1/villager/enquiries/'.$id.'/reply', ['message' => '  Yes, we can arrange a village visit.  '])
            ->assertOk()->assertJsonPath('data.status', 'replied')
            ->assertJsonPath('data.reply.message', 'Yes, we can arrange a village visit.')
            ->assertJsonPath('data.reply.name', 'Village host')
            ->assertJsonPath('data.reply.replied_at', now()->toIso8601String())
            ->assertJsonMissingPath('data.replied_by');

        $this->assertDatabaseHas('enquiries', ['id' => $id, 'status' => 'replied', 'replied_by' => $host->user_id,
            'reply_message' => 'Yes, we can arrange a village visit.', 'replied_at' => now()->toDateTimeString()]);
        $host->user->update(['name' => 'Renamed host']);
        $this->withToken($touristToken)->getJson('/api/v1/tourist/enquiries/'.$id)->assertOk()
            ->assertJsonPath('data.reply.name', 'Village host')->assertJsonPath('data.reply.message', 'Yes, we can arrange a village visit.');
        $this->getJson('/api/v1/tourist/enquiries')->assertOk()->assertJsonPath('data.0.status', 'replied');
        $this->withToken($hostToken)->getJson('/api/v1/villager/enquiries')->assertOk()->assertJsonPath('data.0.status', 'replied');
    }

    public function test_shared_enquiry_reply_can_be_retried_but_cannot_be_overwritten_by_either_host(): void
    {
        $this->freezeTime();
        $host = $this->host();
        $second = $this->host();
        $enquiry = Enquiry::factory()->create();
        $enquiry->recipients()->attach([$host->id, $second->id]);
        $firstToken = app(VillagerSession::class)->issue($host->phone);
        $secondToken = app(VillagerSession::class)->issue($second->phone);
        $path = '/api/v1/villager/enquiries/'.$enquiry->id.'/reply';
        $reply = ['message' => 'Yes, you are welcome to visit.'];

        $this->withToken($firstToken)->postJson($path, $reply)->assertOk();
        $repliedAt = $enquiry->fresh()->replied_at;
        $this->travel(1)->minutes();
        $this->postJson($path, $reply)->assertOk();
        $this->postJson($path, ['message' => 'Replace the original reply.'])->assertConflict();
        $this->withToken($secondToken)->postJson($path, $reply)->assertConflict();
        $this->getJson('/api/v1/villager/enquiries/'.$enquiry->id)->assertOk()->assertJsonPath('data.reply.message', $reply['message']);

        $saved = $enquiry->fresh();
        $this->assertSame($host->user_id, $saved->replied_by);
        $this->assertSame($reply['message'], $saved->reply_message);
        $this->assertSame($repliedAt->toIso8601String(), $saved->replied_at->toIso8601String());
    }

    public function test_unassigned_pending_inactive_expired_and_wrong_role_accounts_cannot_reply(): void
    {
        $host = $this->host();
        $other = $this->host();
        $enquiry = Enquiry::factory()->create();
        $enquiry->recipients()->attach($host->id);
        $path = '/api/v1/villager/enquiries/'.$enquiry->id.'/reply';
        $reply = ['message' => 'A private response.'];
        $this->postJson($path, $reply)->assertUnauthorized();
        [$touristToken] = $this->tourist();
        $this->withToken($touristToken)->postJson($path, $reply)->assertUnauthorized();
        $this->withToken(app(VillagerSession::class)->issue($other->phone))->postJson($path, $reply)->assertNotFound();
        $token = app(VillagerSession::class)->issue($host->phone);
        $host->forceFill(['approval_status' => 'pending'])->save();
        $this->withToken($token)->postJson($path, $reply)->assertForbidden();
        $host->forceFill(['approval_status' => 'approved'])->save();
        $host->user->forceFill(['is_active' => false])->save();
        $this->postJson($path, $reply)->assertForbidden();
        $host->user->forceFill(['is_active' => true])->save();
        DB::table('villager_sessions')->where('token_hash', hash('sha256', $token))->update(['expires_at' => now()->subMinute()]);
        $this->postJson($path, $reply)->assertUnauthorized();

        $this->assertDatabaseHas('enquiries', ['id' => $enquiry->id, 'status' => 'pending', 'reply_message' => null, 'replied_by' => null, 'replied_at' => null]);
    }

    public function test_reply_rejects_empty_long_and_forged_fields_without_changing_the_enquiry(): void
    {
        $host = $this->host();
        $enquiry = Enquiry::factory()->create();
        $enquiry->recipients()->attach($host->id);
        $path = '/api/v1/villager/enquiries/'.$enquiry->id.'/reply';
        $this->withToken(app(VillagerSession::class)->issue($host->phone));

        foreach ([[], ['message' => '   '], ['message' => str_repeat('a', 2001)], ['message' => ['invalid']]] as $invalid) {
            $this->postJson($path, $invalid)->assertJsonValidationErrors('message');
        }
        $this->postJson($path, ['message' => 'A reply', 'replied_by' => 1, 'status' => 'replied'])->assertUnprocessable();
        $this->assertDatabaseHas('enquiries', ['id' => $enquiry->id, 'status' => 'pending', 'reply_message' => null]);
        $this->postJson($path, ['message' => str_repeat('a', 2000)])->assertOk();
    }

    public function test_reply_limit_is_separate_from_inbox_reads_and_duplicate_retries_are_throttled(): void
    {
        $host = $this->host();
        $enquiry = Enquiry::factory()->create();
        $enquiry->recipients()->attach($host->id);
        $this->withToken(app(VillagerSession::class)->issue($host->phone));
        for ($read = 0; $read < 12; $read++) {
            $this->getJson('/api/v1/villager/enquiries/'.$enquiry->id)->assertOk();
        }
        $path = '/api/v1/villager/enquiries/'.$enquiry->id.'/reply';
        for ($reply = 0; $reply < 10; $reply++) {
            $this->postJson($path, ['message' => 'A saved response.'])->assertOk();
        }
        $this->postJson($path, ['message' => 'A saved response.'])->assertTooManyRequests();
        $this->assertDatabaseCount('enquiries', 1);
    }
}
