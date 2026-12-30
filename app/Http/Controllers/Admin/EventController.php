<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Category;
use App\Models\District;
use App\Models\Event;
use App\Models\EventType;
use App\Models\State;
use App\Models\User;
use App\Models\Village;
use App\Services\AdminContentForms;
use App\Services\AdminContentPhotos;
use App\Services\AdminVillagerAssignments;
use App\Services\ContentOwnership;
use App\Services\EventTypeSelection;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\Rule;
use Illuminate\View\View;

class EventController extends Controller
{
    public function index(Request $request): View
    {
        $filters = $request->validate([
            'search' => ['nullable', 'string', 'max:100'],
            'status' => ['nullable', Rule::in(['pending', 'approved', 'deapproved', 'deactivated'])],
            'state_id' => ['nullable', 'integer', Rule::exists('states', 'id')],
        ]);

        return view('admin.events.index', [
            'events' => Event::query()->with(['villages:id,name,district,state', 'photos'])
                ->when($filters['search'] ?? null, fn ($query, $search) => $query->where('name', 'like', '%'.$search.'%'))
                ->when($filters['status'] ?? null, fn ($query, $status) => $query->where('status', $status))
                ->when($filters['state_id'] ?? null, fn ($query, $stateId) => $query->whereHas('villages', fn ($villages) => $villages->where('state_id', $stateId)))
                ->latest('id')->paginate(15)->withQueryString(),
            'filters' => $filters,
            'states' => State::query()->orderBy('name')->get(['id', 'name']),
            'admin' => $request->attributes->get('admin_identity')['user'],
        ]);
    }

    public function create(Request $request): View
    {
        return view('admin.events.form', $this->formData($request));
    }

    public function store(Request $request, AdminContentPhotos $photos, EventTypeSelection $typeSelection): RedirectResponse
    {
        $data = $this->validatedEvent($request);
        $photoData = $photos->validate($request);
        try {
            $event = DB::transaction(function () use ($data, $request, $photos, $photoData, $typeSelection): Event {
                $data['attributes']['types'] = $typeSelection->types($data['attributes']['types'] ?? [], $data['new_event_type_name']);
                $event = new Event;
                $event->fill($data['attributes']);
                $event->forceFill(['created_by' => $request->attributes->get('admin_identity')['user']->id])->save();
                $event->villages()->sync($data['village_ids']);
                $event->villagers()->sync($data['villager_ids']);
                $photos->save($event, $photoData);
                $event->refresh();
                $this->changeStatus($request->attributes->get('admin_identity')['user'], $event, ['pending'], 'approved', $event->version);
                Log::info('Event added and approved.', ['event_id' => $event->id, 'admin_id' => $event->created_by]);

                return $event;
            }, 3);
        } catch (\Throwable $exception) {
            $photos->cleanup();
            throw $exception;
        }

        return redirect()->route('admin.events.show', $event)->with('status', 'Event added and approved.');
    }

    public function show(Request $request, Event $event): View
    {
        return view('admin.events.show', [
            'event' => $event->load(['villages', 'villagers.user', 'reviewer', 'photos']),
            'reviews' => DB::table('event_reviews')->where('event_id', $event->id)->orderByDesc('version')->get(),
            'admin' => $request->attributes->get('admin_identity')['user'],
        ]);
    }

    public function edit(Request $request, Event $event): View
    {
        return view('admin.events.form', [...$this->formData($request), 'event' => $event->load(['villages', 'villagers', 'photos'])]);
    }

    public function update(Request $request, Event $event, AdminContentPhotos $photos, EventTypeSelection $typeSelection): RedirectResponse
    {
        $data = $this->validatedEvent($request, $event);
        $photoData = $photos->validate($request, $event);
        try {
            $removedPaths = DB::transaction(function () use ($event, $data, $request, $photos, $photoData, $typeSelection): array {
                $locked = Event::query()->whereKey($event->id)->lockForUpdate()->firstOrFail();
                abort_unless($locked->version === $request->integer('version'), 409, 'This event has changed. Reload it before editing.');
                $data['attributes']['types'] = $typeSelection->types($data['attributes']['types'] ?? [], $data['new_event_type_name']);
                $locked->fill($data['attributes']);
                $locked->forceFill(['version' => $locked->version + 1])->save();
                $locked->villages()->sync($data['village_ids']);
                $locked->villagers()->sync($data['villager_ids']);
                $removedPaths = $photos->updateExisting($locked->load('photos'), $photoData);
                $photos->save($locked, $photoData);
                Log::info('Event updated by admin.', ['event_id' => $locked->id, 'admin_id' => $request->attributes->get('admin_identity')['user']->id, 'status' => $locked->status, 'version' => $locked->version]);

                return $removedPaths;
            }, 3);
        } catch (\Throwable $exception) {
            $photos->cleanup();
            throw $exception;
        }
        Storage::disk('local')->delete($removedPaths);

        return redirect()->route('admin.events.show', $event)->with('status', 'Event updated. Approval status is unchanged.');
    }

    public function approve(Request $request, Event $event): RedirectResponse
    {
        return $this->transition($request, $event, ['pending', 'deapproved'], 'approved');
    }

    public function deapprove(Request $request, Event $event): RedirectResponse
    {
        return $this->transition($request, $event, ['approved'], 'deapproved');
    }

    public function deactivate(Request $request, Event $event): RedirectResponse
    {
        return $this->transition($request, $event, ['pending', 'approved', 'deapproved'], 'deactivated');
    }

    public function reactivate(Request $request, Event $event): RedirectResponse
    {
        return $this->transition($request, $event, ['deactivated'], 'approved')->with('status', 'Event reactivated.');
    }

    /** @return array<string, mixed> */
    private function formData(Request $request): array
    {
        return [
            'states' => State::query()->where('status', 'active')->orderBy('name')->get(['id', 'name']),
            'districts' => District::query()->where('status', 'active')->orderBy('name')->get(['id', 'state_id', 'name']),
            'villages' => Village::query()->active()->whereNotNull('state_id')->whereNotNull('district_id')->orderBy('name')->get(['id', 'name', 'district_id']),
            'villagers' => app(AdminVillagerAssignments::class)->options(),
            'types' => EventType::query()->where('status', 'active')->orderBy('name')->get(['name'])->map(fn (EventType $type): object => (object) ['id' => $type->name, 'name' => $type->name]),
            'admin' => $request->attributes->get('admin_identity')['user'],
        ];
    }

    /** @return array{attributes: array<string, mixed>, village_ids: array<int, int|string>, new_event_type_name: ?string} */
    private function validatedEvent(Request $request, ?Event $event = null): array
    {
        return app(AdminContentForms::class)->event($request, $event);
    }

    /** @param list<string> $from */
    private function transition(Request $request, Event $event, array $from, string $to): RedirectResponse
    {
        abort_if(array_diff(array_keys($request->except('_token')), ['version']) !== [], 422);
        $request->validate(['version' => ['required', 'integer', 'min:1']]);
        $this->changeStatus($request->attributes->get('admin_identity')['user'], $event, $from, $to, $request->integer('version'));

        return redirect()->route('admin.events.show', $event)->with('status', 'Event '.($to === 'deapproved' ? 'disapproved' : $to).'.');
    }

    /** @param list<string> $from */
    private function changeStatus(User $admin, Event $event, array $from, string $to, int $expectedVersion): void
    {
        DB::transaction(function () use ($admin, $event, $from, $to, $expectedVersion): void {
            $locked = Event::query()->whereKey($event->id)->lockForUpdate()->firstOrFail();
            abort_unless($locked->version === $expectedVersion && in_array($locked->status, $from, true), 409, 'This event has changed. Reload it before continuing.');
            if ($to === 'approved') {
                app(ContentOwnership::class)->assertPublishable($locked);
                abort_unless(Category::query()->active()->whereKey($locked->category_id)->lockForUpdate()->first(), 409, 'The listing category is inactive.');
                $villages = $locked->villages()->lockForUpdate()->get();
                abort_unless($villages->isNotEmpty() && $villages->every(fn (Village $village): bool => $village->status === 'active'), 409, 'A selected village is inactive.');
                $location = $villages->first();
                abort_unless($location->state_id && $location->district_id
                    && $villages->every(fn (Village $village): bool => $village->state_id === $location->state_id && $village->district_id === $location->district_id), 409, 'Selected villages must share an active district.');
                abort_unless(State::query()->whereKey($location->state_id)->where('status', 'active')->lockForUpdate()->first(), 409, 'The selected state is inactive.');
                abort_unless(District::query()->whereKey($location->district_id)->where('state_id', $location->state_id)->where('status', 'active')->lockForUpdate()->first(), 409, 'The selected district is inactive.');
                $types = $locked->listingTypes()->lockForUpdate()->get();
                abort_unless($types->every(fn (EventType $type): bool => $type->status === 'active'), 409, 'A selected event type is inactive.');
            }
            DB::table('event_reviews')->insert([
                'event_id' => $locked->id,
                'version' => $locked->version,
                'decision' => $to,
                'reviewed_by' => $admin->id,
                'created_at' => now(),
            ]);
            $locked->forceFill([
                'status' => $to,
                'version' => $locked->version + 1,
                'reviewed_by' => $to === 'deactivated' ? $locked->reviewed_by : $admin->id,
                'reviewed_at' => $to === 'deactivated' ? $locked->reviewed_at : now(),
                'deactivated_by' => $to === 'deactivated' ? $admin->id : null,
                'deactivated_at' => $to === 'deactivated' ? now() : null,
            ])->save();
            Log::info('Event status changed.', ['event_id' => $locked->id, 'status' => $to, 'admin_id' => $admin->id, 'version' => $locked->version]);
        }, 3);
    }
}
