<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\Listing;
use App\Models\VillagerProfile;
use App\Services\VillagerSession;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class VillagerListingApiTest extends TestCase
{
    use RefreshDatabase;

    private function signIn(VillagerProfile $profile): void
    {
        $this->withToken(app(VillagerSession::class)->issue($profile->phone));
    }

    /** @return array<string, mixed> */
    private function details(string $type = 'product', int $version = 0): array
    {
        return [
            'title' => 'Handmade village artwork', 'description' => 'Handmade artwork created by our local village artists.',
            'type' => $type, 'category_id' => Category::factory()->create()->id,
            'price' => 250, 'price_unit' => Listing::PRICE_UNITS[$type][0],
            'photos' => ['assets/images/craft.jpg'], 'submission_version' => $version,
            ...($type === 'event' ? [
                'event_date' => now()->addDays(2)->toISOString(),
                'event_end_date' => now()->addDays(2)->addHours(2)->toISOString(),
                'event_venue' => 'Village community courtyard',
            ] : []),
        ];
    }

    public function test_approved_owner_can_create_all_types_read_and_reload_their_saved_listings(): void
    {
        $this->freezeTime();
        $owner = VillagerProfile::factory()->create(['approval_status' => 'approved']);
        $this->signIn($owner);
        foreach (Listing::TYPES as $type) {
            $data = $this->details($type);
            $response = $this->postJson('/api/v1/villager/listings', $data)->assertCreated()
                ->assertJsonPath('data.status', 'pending')->assertJsonPath('data.submission_version', 1)
                ->assertJsonPath('data.village.id', $owner->village_id)->assertJsonPath('data.host', $owner->user->name)
                ->assertJsonPath('data.category.id', $data['category_id'])->assertJsonPath('data.photos', $data['photos']);
            $id = $response->json('data.id');
            $this->assertDatabaseHas('listings', ['id' => $id, 'villager_profile_id' => $owner->id, 'status' => 'pending', 'type' => $type]);
            $this->getJson('/api/v1/villager/listings/'.$id)->assertOk()->assertJsonPath('data.id', $id)
                ->assertJsonMissingPath('data.owner_phone')->assertJsonMissingPath('data.address');
        }
        $this->signIn($owner);
        $this->getJson('/api/v1/villager/listings')->assertOk()->assertJsonCount(4, 'data')->assertJsonPath('meta.total', 4);
        $this->getJson('/api/v1/listings')->assertNotFound();
    }

    public function test_editing_approved_or_rejected_listings_resubmits_for_review_and_rejects_stale_changes(): void
    {
        $this->freezeTime();
        $owner = VillagerProfile::factory()->create(['approval_status' => 'approved']);
        $this->signIn($owner);
        foreach (['approved', 'rejected'] as $status) {
            $listing = Listing::factory()->create(['villager_profile_id' => $owner->id, 'status' => $status, 'rejection_reason' => 'Add details.', 'reviewed_at' => now()]);
            $data = $this->details(version: 1);
            $this->putJson('/api/v1/villager/listings/'.$listing->id, $data)->assertOk()
                ->assertJsonPath('data.status', 'pending')->assertJsonPath('data.submission_version', 2)->assertJsonPath('data.rejection_reason', null);
            $this->assertDatabaseHas('listings', ['id' => $listing->id, 'status' => 'pending', 'reviewed_at' => null, 'submission_version' => 2]);
            $this->putJson('/api/v1/villager/listings/'.$listing->id, $data)->assertConflict();
            $this->putJson('/api/v1/villager/listings/'.$listing->id, [...$this->details('service', 2)])->assertConflict();
        }
    }

    public function test_retirement_keeps_the_record_and_cannot_be_edited_or_repeated(): void
    {
        $listing = Listing::factory()->create(['status' => 'approved']);
        $this->signIn($listing->owner);
        $this->postJson('/api/v1/villager/listings/'.$listing->id.'/retire', ['submission_version' => 1])->assertOk()
            ->assertJsonPath('data.status', 'retired')->assertJsonPath('data.submission_version', 2);
        $this->assertDatabaseHas('listings', ['id' => $listing->id, 'status' => 'retired']);
        $this->putJson('/api/v1/villager/listings/'.$listing->id, $this->details(version: 2))->assertConflict();
        $this->postJson('/api/v1/villager/listings/'.$listing->id.'/retire', ['submission_version' => 2])->assertConflict();
        $this->getJson('/api/v1/villager/listings?status=retired')->assertOk()->assertJsonCount(1, 'data');
    }

    public function test_deactivation_and_reactivation_keep_the_same_listing_and_require_review_again(): void
    {
        $this->freezeTime();
        $listing = Listing::factory()->create(['status' => 'approved', 'reviewed_at' => now(), 'rejection_reason' => 'Old feedback']);
        $this->signIn($listing->owner);
        $this->postJson('/api/v1/villager/listings/'.$listing->id.'/deactivate', ['submission_version' => 1])->assertOk()
            ->assertJsonPath('data.status', 'retired')->assertJsonPath('data.submission_version', 2);
        $data = [...$this->details(version: 2), 'title' => 'Updated village artwork'];
        $this->postJson('/api/v1/villager/listings/'.$listing->id.'/reactivate', $data)->assertOk()
            ->assertJsonPath('data.id', $listing->id)->assertJsonPath('data.status', 'pending')
            ->assertJsonPath('data.submission_version', 3)->assertJsonPath('data.rejection_reason', null);
        $this->assertDatabaseHas('listings', [
            'id' => $listing->id, 'villager_profile_id' => $listing->villager_profile_id, 'title' => 'Updated village artwork',
            'status' => 'pending', 'reviewed_by' => null, 'reviewed_at' => null, 'submission_version' => 3,
        ]);
        $this->assertDatabaseCount('listings', 1);
        $this->postJson('/api/v1/villager/listings/'.$listing->id.'/reactivate', $data)->assertConflict();
        $this->postJson('/api/v1/villager/listings/'.$listing->id.'/reactivate', [...$data, 'submission_version' => 3])->assertConflict();
        $this->postJson('/api/v1/villager/listings/'.$listing->id.'/deactivate', ['submission_version' => 2])->assertConflict();
    }

    public function test_reactivation_revalidates_dates_categories_and_village_before_changing_status(): void
    {
        $this->freezeTime();
        $listing = Listing::factory()->create(['type' => 'event', 'status' => 'retired', 'event_date' => now()->subDay(), 'price_unit' => 'person']);
        $this->signIn($listing->owner);
        $path = '/api/v1/villager/listings/'.$listing->id.'/reactivate';
        $data = $this->details('event', 1);
        $this->postJson($path, [...$data, 'event_date' => now()->subDay()->toISOString()])->assertUnprocessable()->assertJsonValidationErrors('event_date');
        Category::findOrFail($data['category_id'])->forceFill(['status' => 'retired'])->save();
        $this->postJson($path, $data)->assertUnprocessable()->assertJsonValidationErrors('category_id');
        $data['category_id'] = Category::factory()->create()->id;
        $this->postJson($path, [...$data, 'status' => 'approved'])->assertUnprocessable();
        $listing->village->forceFill(['status' => 'retired'])->save();
        $this->postJson($path, $data)->assertUnprocessable()->assertJsonPath('message', 'Your village is currently unavailable. Contact the SETU team.');
        $this->assertDatabaseHas('listings', ['id' => $listing->id, 'status' => 'retired', 'submission_version' => 1]);
        $listing->village->forceFill(['status' => 'active'])->save();
        $this->postJson($path, $data)->assertOk()->assertJsonPath('data.status', 'pending');
    }

    public function test_deactivation_and_reactivation_enforce_identity_ownership_and_approval(): void
    {
        $listing = Listing::factory()->create(['status' => 'retired']);
        $data = $this->details(version: 1);
        $prefix = '/api/v1/villager/listings/'.$listing->id;
        $this->postJson($prefix.'/deactivate', ['submission_version' => 1])->assertUnauthorized();
        $this->postJson($prefix.'/reactivate', $data)->assertUnauthorized();
        $other = VillagerProfile::factory()->create(['approval_status' => 'approved']);
        $this->signIn($other);
        foreach ([$listing->id, 99999] as $id) {
            $this->postJson('/api/v1/villager/listings/'.$id.'/deactivate', ['submission_version' => 1])->assertNotFound();
            $this->postJson('/api/v1/villager/listings/'.$id.'/reactivate', $data)->assertNotFound();
        }
        $this->signIn($listing->owner);
        $listing->owner->forceFill(['approval_status' => 'pending'])->save();
        $this->postJson($prefix.'/deactivate', ['submission_version' => 1])->assertForbidden();
        $this->postJson($prefix.'/reactivate', $data)->assertForbidden();
        $listing->owner->forceFill(['approval_status' => 'approved'])->save();
        $listing->owner->user->forceFill(['is_active' => false])->save();
        $this->postJson($prefix.'/reactivate', $data)->assertForbidden();
        $this->assertDatabaseHas('listings', ['id' => $listing->id, 'status' => 'retired', 'submission_version' => 1]);
    }

    public function test_other_owners_and_missing_ids_are_not_readable_or_editable(): void
    {
        $foreign = Listing::factory()->create();
        $owned = Listing::factory()->create();
        $this->signIn($owned->owner);
        $this->getJson('/api/v1/villager/listings')->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.id', $owned->id);
        foreach ([$foreign->id, 99999] as $id) {
            $this->getJson('/api/v1/villager/listings/'.$id)->assertNotFound();
            $this->putJson('/api/v1/villager/listings/'.$id, $this->details(version: 1))->assertNotFound();
            $this->postJson('/api/v1/villager/listings/'.$id.'/retire', ['submission_version' => 1])->assertNotFound();
        }
        $this->assertDatabaseHas('listings', ['id' => $foreign->id, 'submission_version' => 1]);
    }

    public function test_unapproved_disabled_removed_and_non_villager_accounts_are_blocked(): void
    {
        $data = $this->details();
        $this->getJson('/api/v1/villager/listings')->assertUnauthorized();
        foreach (['pending', 'rejected'] as $status) {
            $owner = VillagerProfile::factory()->create(['approval_status' => $status]);
            $this->signIn($owner);
            $this->getJson('/api/v1/villager/listings')->assertForbidden();
            $this->postJson('/api/v1/villager/listings', $data)->assertForbidden();
        }
        $owner = VillagerProfile::factory()->create(['approval_status' => 'approved']);
        $this->signIn($owner);
        $owner->user->forceFill(['is_active' => false])->save();
        $this->postJson('/api/v1/villager/listings', $data)->assertForbidden();
        $owner->user->forceFill(['is_active' => true, 'role' => 'user'])->save();
        $this->getJson('/api/v1/villager/listings')->assertForbidden();
        $owner->user->forceFill(['role' => 'villager'])->save();
        $owner->delete();
        $this->getJson('/api/v1/villager/listings')->assertForbidden();
        $this->withToken(app(VillagerSession::class)->issue('9876543210'));
        $this->postJson('/api/v1/villager/listings', $data)->assertForbidden();
        $this->assertDatabaseCount('listings', 0);
    }

    public function test_input_validation_prevents_invalid_content_photos_events_or_privileged_fields(): void
    {
        $this->freezeTime();
        $owner = VillagerProfile::factory()->create(['approval_status' => 'approved']);
        $this->signIn($owner);
        $data = $this->details();
        $invalid = [
            ['title' => '  '], ['description' => 'Too short'], ['price' => -1], ['price' => 1.5],
            ['price_unit' => 'night'], ['type' => 'other'], ['type' => []], ['photos' => []],
            ['photos' => array_fill(0, 5, 'assets/images/craft.jpg')],
            ['photos' => ['assets/images/craft.jpg', 'assets/images/craft.jpg']],
            ['photos' => ['file:///private/photo.jpg']], ['photos' => ['https://example.com/photo.jpg']],
            ['category_id' => Category::factory()->create(['status' => 'retired'])->id],
            ['category_id' => 99999], ['event_date' => now()->addDay()->toISOString()],
            ['status' => 'approved'], ['villager_profile_id' => 99], ['village_id' => 99], ['reviewed_by' => 1],
            ['submission_version' => 1],
        ];
        foreach ($invalid as $changes) {
            $this->postJson('/api/v1/villager/listings', [...$data, ...$changes])->assertUnprocessable();
        }
        $event = $this->details('event');
        $this->postJson('/api/v1/villager/listings', [...$event, 'event_date' => now()->subDay()->toISOString()])->assertUnprocessable()->assertJsonValidationErrors('event_date');
        $this->postJson('/api/v1/villager/listings', [...$event, 'event_end_date' => $event['event_date']])->assertUnprocessable()->assertJsonValidationErrors('event_end_date');
        $this->postJson('/api/v1/villager/listings', [...$event, 'event_venue' => ''])->assertUnprocessable()->assertJsonValidationErrors('event_venue');
        $owner->village->forceFill(['status' => 'retired'])->save();
        $this->postJson('/api/v1/villager/listings', $data)->assertUnprocessable()->assertJsonPath('message', 'Your village is currently unavailable. Contact the SETU team.');
        $this->assertDatabaseCount('listings', 0);
    }

    public function test_event_times_are_stored_in_utc_and_an_optional_end_can_be_removed(): void
    {
        $this->freezeTime();
        $owner = VillagerProfile::factory()->create(['approval_status' => 'approved']);
        $this->signIn($owner);
        $data = [...$this->details('event'), 'event_date' => '2027-01-04T10:00:00+05:30', 'event_end_date' => '2027-01-04T12:00:00+05:30'];
        $response = $this->postJson('/api/v1/villager/listings', $data)->assertCreated()
            ->assertJsonPath('data.event_date', '2027-01-04T04:30:00.000000Z')
            ->assertJsonPath('data.event_end_date', '2027-01-04T06:30:00.000000Z');
        unset($data['event_end_date']);
        $data['submission_version'] = 1;
        $this->putJson('/api/v1/villager/listings/'.$response->json('data.id'), $data)->assertOk()
            ->assertJsonPath('data.event_date', '2027-01-04T04:30:00.000000Z')->assertJsonPath('data.event_end_date', null);
    }

    public function test_feed_is_paginated_filterable_and_does_not_depend_on_active_categories(): void
    {
        $owner = VillagerProfile::factory()->create(['approval_status' => 'approved']);
        $this->signIn($owner);
        $category = Category::factory()->create(['status' => 'retired']);
        Listing::factory()->count(21)->create(['villager_profile_id' => $owner->id, 'category_id' => $category->id]);
        Listing::factory()->create(['villager_profile_id' => $owner->id, 'status' => 'rejected']);
        $this->getJson('/api/v1/villager/listings')->assertOk()->assertJsonCount(20, 'data')->assertJsonPath('meta.total', 22);
        $this->getJson('/api/v1/villager/listings?page=2')->assertOk()->assertJsonCount(2, 'data');
        $this->getJson('/api/v1/villager/listings?status=rejected')->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.status', 'rejected');
        $this->getJson('/api/v1/villager/listings?status=other')->assertUnprocessable();
    }
}
