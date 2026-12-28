<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\District;
use App\Models\Event;
use App\Models\EventType;
use App\Models\State;
use App\Models\User;
use App\Models\Village;
use App\Services\AdminToken;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AdminEventTypeSelectionTest extends TestCase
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

    private function eventData(): array
    {
        $state = State::query()->where('name', 'Odisha')->firstOrFail();
        $district = District::query()->firstOrCreate(['state_id' => $state->id, 'name' => 'Koraput']);
        $village = Village::factory()->create(['state_id' => $state->id, 'district_id' => $district->id, 'state' => 'Odisha', 'district' => 'Koraput']);

        return [
            'name' => 'Village celebration',
            'description' => 'A community celebration with local music.',
            'category_id' => Category::factory()->create(['name' => 'Event'])->id,
            'state_id' => $state->id,
            'district_id' => $district->id,
            'latitude' => 19.1234567, 'longitude' => 82.7654321,
            'village_ids' => [$village->id],
            'types' => ['Festival'],
            'time_mode' => 'months',
            'from_month' => 1,
            'to_month' => 2,
        ];
    }

    public function test_add_and_edit_event_can_create_types_from_the_dropdown(): void
    {
        $this->signIn();
        $data = $this->eventData();
        $this->get(route('admin.events.create'))->assertOk()
            ->assertSee('Festival')->assertSee('data-add-option', false)
            ->assertSee('name="new_event_type_name"', false)
            ->assertDontSee('Add a new event type');

        $this->post(route('admin.events.store'), [
            ...$data, 'types' => [], 'new_event_type_name' => 'Harvest Gathering',
        ])->assertRedirect()->assertSessionHasNoErrors();
        $event = Event::query()->firstOrFail();
        $this->assertSame(['Harvest Gathering'], $event->types);
        $this->assertDatabaseHas('event_types', ['name' => 'Harvest Gathering', 'status' => 'active']);
        $this->get(route('admin.events.edit', $event))->assertOk()->assertSee('Harvest Gathering');

        $this->put(route('admin.events.update', $event), [
            ...$data, 'types' => ['Harvest Gathering'], 'new_event_type_name' => 'Dance Festival', 'version' => 2,
        ])->assertRedirect()->assertSessionHasNoErrors();
        $this->assertSame(['Harvest Gathering', 'Dance Festival'], $event->fresh()->types);
    }

    public function test_existing_name_is_reused_and_inactive_name_is_rejected(): void
    {
        $this->signIn();
        $data = $this->eventData();
        $this->post(route('admin.events.store'), [
            ...$data, 'types' => [], 'new_event_type_name' => 'festival',
        ])->assertRedirect()->assertSessionHasNoErrors();
        $this->assertSame(['Festival'], Event::query()->firstOrFail()->types);
        $this->assertSame(1, EventType::query()->where('name', 'Festival')->count());

        $disabled = EventType::factory()->create(['name' => 'Disabled type']);
        $disabled->forceFill(['status' => 'disabled'])->save();
        $this->post(route('admin.events.store'), [
            ...$data, 'name' => 'Another event', 'new_event_type_name' => 'Disabled type',
        ])->assertSessionHasErrors('new_event_type_name');
        $this->assertSame(1, Event::query()->count());
    }

    public function test_event_type_master_is_protected_and_used_type_can_be_renamed(): void
    {
        $this->get(route('admin.event-types.index'))->assertRedirect(route('admin.login'));
        $this->signIn();
        $data = $this->eventData();
        $this->get(route('admin.event-types.index'))->assertOk()->assertSee('Festival');
        $this->post(route('admin.event-types.store'), ['name' => 'Oral Storytelling'])->assertRedirect();
        $type = EventType::query()->where('name', 'Oral Storytelling')->firstOrFail();
        $this->put(route('admin.event-types.update', $type), ['version' => $type->fresh()->version, ...['name' => 'Storytelling']])->assertRedirect();
        $this->post(route('admin.event-types.disable', $type))->assertRedirect();
        $this->assertSame('disabled', $type->fresh()->status);
        $this->post(route('admin.event-types.enable', $type))->assertRedirect();
        $this->assertSame('active', $type->fresh()->status);

        $this->post(route('admin.events.store'), $data)->assertRedirect();
        $this->post(route('admin.events.deapprove', Event::query()->firstOrFail()), ['version' => 2])->assertRedirect();
        $event = Event::query()->firstOrFail();
        $used = EventType::query()->where('name', 'Festival')->firstOrFail();
        $this->put(route('admin.event-types.update', $used), ['version' => $used->fresh()->version, ...['name' => 'Changed']])->assertRedirect();
        $this->assertContains('Changed', Event::query()->firstOrFail()->types);
        $this->post(route('admin.event-types.disable', $used))->assertRedirect();
        $this->post(route('admin.events.approve', $event), ['version' => 3])->assertConflict();
    }

    public function test_new_type_is_not_created_when_event_validation_fails(): void
    {
        $this->signIn();
        $data = $this->eventData();
        $this->post(route('admin.events.store'), [
            ...$data, 'name' => '', 'new_event_type_name' => 'Should not be saved',
        ])->assertSessionHasErrors('name');
        $this->assertDatabaseMissing('event_types', ['name' => 'Should not be saved']);

    }
}
