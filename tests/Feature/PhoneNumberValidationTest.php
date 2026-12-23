<?php

namespace Tests\Feature;

use App\Models\AccommodationType;
use App\Models\Category;
use App\Models\District;
use App\Models\OfferingType;
use App\Models\ProductCategory;
use App\Models\State;
use App\Models\Taluka;
use App\Models\User;
use App\Models\Village;
use App\Models\VillagerProfile;
use App\Rules\PhoneNumber;
use App\Services\AdminToken;
use App\Services\ContentModules;
use App\Services\VillagerSession;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Validator;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

class PhoneNumberValidationTest extends TestCase
{
    use RefreshDatabase;

    /** @return array<string, array{mixed, bool}> */
    public static function numbers(): array
    {
        return [
            'starts with six' => ['6123456789', true], 'starts with seven' => ['7123456789', true],
            'starts with eight' => ['8123456789', true], 'starts with nine' => ['9123456789', true],
            'too short' => ['987654321', false], 'too long' => ['98765432100', false],
            'starts with zero' => ['0123456789', false], 'starts below six' => ['5123456789', false],
            'leading space' => [' 9876543210', false], 'trailing space' => ['9876543210 ', false],
            'plus sign' => ['+919876543210', false], 'hyphen' => ['98765-43210', false],
            'parentheses' => ['(020)12345678', false], 'punctuation only' => ['()---()', false],
            'letters' => ['call9876543210', false],
            'comma list' => ['9876543210,9123456789', false], 'slash list' => ['9876543210/9123456789', false],
            'semicolon list' => ['9876543210;9123456789', false], 'space list' => ['9876543210 9123456789', false],
            'misplaced plus' => ['98765+43210', false], 'extra plus' => ['++919876543210', false],
            'unbalanced parentheses' => ['+44 (20 1234-5678', false], 'extension' => ['9876543210 ext 2', false],
            'numeric payload' => [9876543210, false], 'array payload' => [['9876543210'], false],
        ];
    }

    #[DataProvider('numbers')]
    public function test_general_phone_validation_accepts_only_ten_digit_indian_mobile_numbers(mixed $number, bool $valid): void
    {
        $validator = Validator::make(['phone' => $number], ['phone' => ['required', new PhoneNumber]]);

        $this->assertSame($valid, $validator->passes());
        if (! $valid) {
            $this->assertSame(PhoneNumber::MESSAGE, $validator->errors()->first('phone'));
        }
    }

    /** @return array<string, array{string, bool}> */
    public static function listingEditors(): array
    {
        return ['admin event' => ['events', false], 'admin business' => ['local-businesses', false],
            'admin stay' => ['accommodations', false], 'app event' => ['events', true],
            'app business' => ['local-businesses', true], 'app stay' => ['accommodations', true]];
    }

    #[DataProvider('listingEditors')]
    public function test_listing_editors_reject_invalid_contacts_before_saving(string $module, bool $villager): void
    {
        config()->set('admin.jwt_key', str_repeat('a', 64));
        $state = State::query()->where('name', 'Odisha')->firstOrFail();
        $district = District::query()->firstOrCreate(['name' => 'Koraput', 'state_id' => $state->id]);
        $village = Village::factory()->create(['state_id' => $state->id, 'district_id' => $district->id]);
        $data = ['name' => 'Village contact test', 'description' => 'Meet local makers and explore local heritage.',
            'latitude' => 19.1234567, 'longitude' => 82.7654321, 'state_id' => $state->id, 'district_id' => $district->id, 'village_ids' => [$village->id]];
        $categoryName = match ($module) {
            'events' => 'Event', 'local-businesses' => 'Product', default => 'Accommodation'
        };
        $data['category_id'] = Category::query()->firstOrCreate(['name' => $categoryName], ['status' => 'active'])->id;
        if ($module === 'events') {
            $data += ['types' => ['Festival'], 'time_mode' => 'months', 'from_month' => 1, 'to_month' => 2];
        } elseif ($module === 'local-businesses') {
            $data += ['contact_person' => 'Artisan', 'offering_type_ids' => [OfferingType::query()->firstOrFail()->id],
                'product_category_ids' => [ProductCategory::query()->firstOrFail()->id]];
        } else {
            $data += ['taluka_id' => Taluka::query()->create(['name' => 'Jeypore', 'state_id' => $state->id, 'district_id' => $district->id])->id,
                'accommodation_type_id' => AccommodationType::query()->firstOrCreate(['name' => 'Homestay'])->id];
        }
        if ($villager) {
            $host = VillagerProfile::factory()->create(['village_id' => $village->id, 'approval_status' => 'approved']);
            $this->withToken(app(VillagerSession::class)->issue($host->phone));
            $path = '/api/v1/villager/content/'.$module;
        } else {
            $admin = User::factory()->create(['role' => 'super_admin', 'is_active' => true]);
            $this->withCookie('admin_token', app(AdminToken::class)->issue($admin));
            $path = route('admin.'.$module.'.store');
            $this->get(route('admin.'.$module.'.create'))->assertOk()->assertSee(PhoneNumber::HTML_PATTERN);
        }
        $key = $module === 'accommodations' ? 'contact_numbers' : 'contact_number';
        $errorKey = $module === 'accommodations' ? 'contact_numbers.0' : 'contact_number';
        $class = ContentModules::MODELS[$module];
        foreach (['------', '987654321', '98765432100', '5123456789', '9876543210,9123456789', '+442012345678', '4420 12345678', ' 442012345678', '442012345678 '] as $invalid) {
            $payload = [...$data, $key => $module === 'accommodations' ? [$invalid] : $invalid];
            if ($villager) {
                $this->postJson($path, $payload)->assertUnprocessable()->assertJsonValidationErrors($errorKey);
            } else {
                $this->post($path, $payload)->assertRedirect()->assertSessionHasErrors($errorKey);
            }
            $this->assertSame(0, $class::query()->count());
        }
        $valid = '9876543210';
        $payload = [...$data, $key => $module === 'accommodations' ? [$valid] : $valid];
        if ($villager) {
            $this->postJson($path, $payload)->assertSuccessful();
        } else {
            $this->post($path, $payload)->assertRedirect()->assertSessionHasNoErrors();
        }
        $record = $class::query()->firstOrFail();
        $this->assertSame($valid, $module === 'accommodations' ? $record->contacts->first()->number : $record->contact_number);
    }

    public function test_admin_tourist_phone_validation_rejects_bad_numbers_and_keeps_optional_blank(): void
    {
        config()->set('admin.jwt_key', str_repeat('b', 64));
        $admin = User::factory()->create(['role' => 'super_admin', 'is_active' => true]);
        $this->withCookie('admin_token', app(AdminToken::class)->issue($admin));
        $data = ['name' => 'Traveller', 'email' => 'phone-test@example.test', 'address' => ''];
        $this->get(route('admin.tourists.create'))->assertOk()->assertSee(PhoneNumber::HTML_PATTERN);
        $this->post(route('admin.tourists.store'), [...$data, 'phone' => '1234567890123456'])
            ->assertRedirect()->assertSessionHasErrors('phone');
        $this->assertDatabaseMissing('users', ['email' => $data['email']]);
        $this->post(route('admin.tourists.store'), [...$data, 'phone' => ''])->assertRedirect()->assertSessionHasNoErrors();
        $this->assertDatabaseHas('tourist_profiles', ['phone' => '']);
    }
}
