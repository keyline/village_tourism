<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\District;
use App\Models\LocalBusiness;
use App\Models\OfferingType;
use App\Models\ProductCategory;
use App\Models\State;
use App\Models\User;
use App\Models\Village;
use App\Models\VillagerProfile;
use App\Services\AdminToken;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class AdminLocalBusinessTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        config()->set('admin.jwt_key', bin2hex(random_bytes(32)));
    }

    private function signIn(): void
    {
        $admin = User::factory()->create(['role' => 'super_admin', 'is_active' => true]);
        $this->withCookie('admin_token', app(AdminToken::class)->issue($admin));
    }

    /** @return array<string, mixed> */
    private function details(): array
    {
        $state = State::query()->where('name', 'Odisha')->firstOrFail();
        $district = District::query()->firstOrCreate(['state_id' => $state->id, 'name' => 'Koraput']);
        $attributes = ['state_id' => $state->id, 'district_id' => $district->id, 'state' => 'Odisha', 'district' => 'Koraput'];
        $first = Village::factory()->create($attributes);
        $second = Village::factory()->create($attributes);

        return [
            'name' => 'Sabai craft',
            'description' => 'Handwoven baskets made from Sabai grass.',
            'contact_person' => 'Padmini Naik',
            'contact_number' => '9876543210',
            'website' => 'www.indiaheritagehaat.com',
            'category_id' => Category::factory()->create(['name' => 'Product'])->id,
            'offering_type_ids' => [OfferingType::query()->where('name', 'Sabai Craft')->value('id')],
            'product_category_ids' => ProductCategory::query()->pluck('id')->all(),
            'state_id' => $state->id,
            'district_id' => $district->id,
            'latitude' => 19.1234567, 'longitude' => 82.7654321,
            'village_ids' => [$first->id, $second->id],
        ];
    }

    public function test_only_name_state_district_village_and_both_categories_are_required_on_create_and_edit(): void
    {
        $this->signIn();
        $data = $this->details();
        $requiredFields = collect($data)->only([
            'name', 'state_id', 'district_id', 'village_ids', 'offering_type_ids', 'product_category_ids',
        ])->all();

        $this->get(route('admin.local-businesses.create'))->assertOk()->assertDontSee('(optional)')
            ->assertDontSee('Listing location')->assertDontSee('name="latitude"', false)->assertDontSee('name="longitude"', false);
        $this->post(route('admin.local-businesses.store'), [])
            ->assertSessionHasErrors(['name', 'state_id', 'district_id', 'village_ids', 'offering_type_ids', 'product_category_ids']);
        $this->post(route('admin.local-businesses.store'), $requiredFields)
            ->assertRedirect()->assertSessionHasNoErrors();

        $business = LocalBusiness::query()->firstOrFail();
        $this->assertNull($business->contact_person);
        $this->assertNull($business->contact_number);
        $this->assertNull($business->description);
        $this->assertSame(0, $business->photos()->count());
        $this->get(route('admin.local-businesses.show', $business))->assertOk()->assertSee('Disapprove')->assertDontSee('Deapprove')->assertDontSee('>Delete</button>', false);
        $this->get(route('admin.local-businesses.edit', $business))->assertOk()->assertDontSee('(optional)')
            ->assertDontSee('Listing location')->assertDontSee('name="latitude"', false)->assertDontSee('name="longitude"', false);

        $this->put(route('admin.local-businesses.update', $business), [...$requiredFields, 'name' => 'Updated local business', 'version' => 2])
            ->assertRedirect()->assertSessionHasNoErrors();
        $this->assertSame('Updated local business', $business->fresh()->name);
    }

    public function test_business_review_and_photo_workflow(): void
    {
        Storage::fake('local');
        $data = $this->details();
        $data['youtube_video_urls'] = ['https://www.youtube.com/watch?v=dQw4w9WgXcQ'];
        $this->get(route('admin.local-businesses.create'))->assertRedirect(route('admin.login'));
        $this->signIn();
        $villager = VillagerProfile::factory()->create(['village_id' => $data['village_ids'][0]]);
        $data['villager_ids'] = [$villager->id];
        $this->get(route('admin.local-businesses.create'))->assertOk()->assertSee('Product categories')->assertDontSee('name="category_id"', false);
        $this->post(route('admin.local-businesses.store'), [...$data, 'photos' => [
            ['file' => UploadedFile::fake()->image('basket.jpg'), 'description' => 'Basket'],
            ['file' => UploadedFile::fake()->image('tray.png')],
        ]])->assertRedirect()->assertSessionHasNoErrors();
        $business = LocalBusiness::query()->firstOrFail();
        $this->assertSame('approved', $business->status);
        $this->assertSame($data['youtube_video_urls'], $business->youtube_video_urls);
        $this->assertSame('https://www.indiaheritagehaat.com', $business->website);
        $this->assertSame(2, $business->villages()->count());
        $this->assertSame([$villager->id], $business->villagers()->pluck('villager_profiles.id')->all());
        $this->get(route('admin.local-businesses.edit', $business))->assertOk()->assertSee('value="'.$villager->id.'" checked', false);
        $this->assertSame(3, $business->productCategories()->count());
        $this->get(route('admin.local-businesses.index'))->assertOk()->assertSee('Show Photos (2)')->assertSee('Basket');
        [$photo, $otherPhoto] = $business->photos()->get()->all();
        $this->get(route('admin.local-businesses.photos.show', [$business, $photo, 'original']))->assertOk()->assertHeader('Content-Type', 'image/jpeg');
        $this->withCookie('admin_token', 'invalid')->get(route('admin.local-businesses.photos.show', [$business, $photo, 'original']))->assertRedirect(route('admin.login'));
        $this->signIn();
        $this->put(route('admin.local-businesses.update', $business), [...$data, 'version' => 2, 'remove_photo_ids' => [(string) $photo->id], 'existing_photo_descriptions' => [$otherPhoto->id => 'Tray'], 'photos' => [
            ['file' => UploadedFile::fake()->image('new.jpg')],
        ]])->assertRedirect()->assertSessionHasNoErrors();
        $this->assertDatabaseMissing('local_business_photos', ['id' => $photo->id]);
        Storage::disk('local')->assertMissing([$photo->path, $photo->thumbnail_path]);
        $this->assertSame('Tray', $otherPhoto->fresh()->description);
        $this->post(route('admin.local-businesses.approve', $business), ['version' => 3])->assertConflict();
        $this->post(route('admin.local-businesses.deapprove', $business), ['version' => 2])->assertConflict();
        $this->post(route('admin.local-businesses.deapprove', $business), ['version' => 3])->assertRedirect();
        $this->post(route('admin.local-businesses.deactivate', $business), ['version' => 4])->assertRedirect();
        $this->get(route('admin.local-businesses.edit', $business))->assertOk();
        $this->assertDatabaseCount('local_business_reviews', 3);
    }

    public function test_invalid_location_category_and_website_are_rejected(): void
    {
        $this->signIn();
        $data = $this->details();
        $otherDistrict = District::query()->create(['state_id' => $data['state_id'], 'name' => 'Mayurbhanj']);
        $otherVillage = Village::factory()->create(['state_id' => $data['state_id'], 'district_id' => $otherDistrict->id]);
        $this->post(route('admin.local-businesses.store'), [...$data, 'village_ids' => [$data['village_ids'][0], $otherVillage->id]])->assertSessionHasErrors('village_ids.1');
        $this->post(route('admin.local-businesses.store'), [...$data, 'website' => 'javascript:alert(1)'])->assertSessionHasErrors('website');
        ProductCategory::query()->findOrFail($data['product_category_ids'][0])->forceFill(['status' => 'disabled'])->save();
        $this->post(route('admin.local-businesses.store'), $data)->assertSessionHasErrors('product_category_ids.0');
        $this->post(route('admin.local-businesses.store'), $data + ['status' => 'approved'])->assertStatus(422);
        $this->assertDatabaseCount('local_businesses', 0);
    }

    public function test_business_can_select_multiple_offering_types_and_add_missing_master_values(): void
    {
        $this->signIn();
        $data = $this->details();
        $otherType = OfferingType::query()->create(['name' => 'Handloom']);

        $this->get(route('admin.local-businesses.create'))->assertOk()
            ->assertSee('name="offering_type_ids[]"', false)
            ->assertSee('name="new_offering_type_name"', false)
            ->assertSee('name="new_product_category_name"', false);

        $this->post(route('admin.local-businesses.store'), [
            ...$data,
            'offering_type_ids' => [...$data['offering_type_ids'], $otherType->id],
            'new_offering_type_name' => 'Woodcraft',
            'new_product_category_name' => 'Wall hangings',
        ])->assertRedirect()->assertSessionHasNoErrors();

        $business = LocalBusiness::query()->firstOrFail();
        $this->assertEqualsCanonicalizing(['Sabai Craft', 'Handloom', 'Woodcraft'], $business->offeringTypes->pluck('name')->all());
        $this->assertContains('Wall hangings', $business->productCategories->pluck('name')->all());
        $this->get(route('admin.local-businesses.edit', $business))->assertOk()->assertSee('Wall hangings');
        $this->get(route('admin.local-businesses.index'))->assertOk()->assertSee('Woodcraft')->assertSee('Wall hangings');

        $this->put(route('admin.local-businesses.update', $business), [
            ...$data,
            'version' => 2,
            'offering_type_ids' => [$otherType->id],
            'product_category_ids' => [],
            'new_product_category_name' => 'Serving trays',
        ])->assertRedirect()->assertSessionHasNoErrors();

        $this->assertSame(['Handloom'], $business->fresh()->offeringTypes->pluck('name')->all());
        $this->assertSame(['Serving trays'], $business->fresh()->productCategories->pluck('name')->all());
        $this->post(route('admin.local-businesses.approve', $business), ['version' => 3])->assertConflict();
        $this->assertSame('approved', $business->fresh()->status);
        $otherType->forceFill(['status' => 'disabled'])->save();
        $this->post(route('admin.local-businesses.deapprove', $business), ['version' => 3])->assertRedirect();
        $this->post(route('admin.local-businesses.approve', $business), ['version' => 4])->assertConflict();
    }

    public function test_rich_description_is_sanitized_on_save_and_display(): void
    {
        $this->signIn();
        $data = $this->details();
        $data['description'] = '<h2>Sabai craft</h2><p><strong>Handwoven</strong> baskets <a href="javascript:alert(1)" onclick="alert(1)">unsafe link</a> <a href="https://example.test/craft">safe link</a><img src=x onerror="alert(1)"><script>alert(1)</script></p>';

        $this->get(route('admin.local-businesses.create'))->assertOk()->assertSee('local-business-editor', false);
        $this->post(route('admin.local-businesses.store'), $data)->assertRedirect()->assertSessionHasNoErrors();
        $business = LocalBusiness::query()->firstOrFail();
        $this->assertStringContainsString('<h2>Sabai craft</h2>', $business->description);
        $this->assertStringContainsString('<strong>Handwoven</strong>', $business->description);
        $this->assertStringContainsString('href="https://example.test/craft"', $business->description);
        foreach (['javascript:', 'onclick', '<script', '<img', 'onerror'] as $unsafe) {
            $this->assertStringNotContainsString($unsafe, $business->description);
        }
        $this->get(route('admin.local-businesses.show', $business))->assertOk()->assertSee('<h2>Sabai craft</h2>', false)->assertDontSee('javascript:');
        $this->get(route('admin.local-businesses.edit', $business))->assertOk()->assertSee('local-business-editor', false);
        $this->put(route('admin.local-businesses.update', $business), [...$data, 'version' => 2, 'description' => '<p>Updated <em>craft</em></p>'])->assertRedirect()->assertSessionHasNoErrors();
        $this->assertSame('<p>Updated <em>craft</em></p>', $business->fresh()->description);
        $this->put(route('admin.local-businesses.update', $business), [...$data, 'version' => 3, 'description' => '<script>alert(1)</script>'])->assertSessionHasErrors('description');
        $this->put(route('admin.local-businesses.update', $business), [...$data, 'version' => 3, 'description' => '<p>&nbsp;</p>'])
            ->assertRedirect()->assertSessionHasNoErrors();
        $this->assertNull($business->fresh()->description);

        $business->forceFill(['description' => '<img src=x onerror="alert(1)"><p>Legacy description</p>'])->save();
        $this->get(route('admin.local-businesses.show', $business))->assertOk()->assertSee('Legacy description')->assertDontSee('onerror');
    }
}
