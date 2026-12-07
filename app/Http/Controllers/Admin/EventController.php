<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Category;
use App\Models\District;
use App\Models\Event;
use App\Models\EventType;
use App\Models\State;
use App\Models\Village;
use App\Rules\YouTubeVideoUrl;
use App\Services\AdminContentPhotos;
use App\Services\AdminVillagerAssignments;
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
        ]);

        return view('admin.events.index', [
            'events' => Event::query()->with(['category:id,name', 'villages:id,name,district,state', 'photos'])
                ->when($filters['search'] ?? null, fn ($query, $search) => $query->where('name', 'like', '%'.$search.'%'))
                ->when($filters['status'] ?? null, fn ($query, $status) => $query->where('status', $status))
                ->latest('id')->paginate(15)->withQueryString(),
            'filters' => $filters,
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
                Log::info('Event added for review.', ['event_id' => $event->id, 'admin_id' => $event->created_by]);

                return $event;
            }, 3);
        } catch (\Throwable $exception) {
            $photos->cleanup();
            throw $exception;
        }

        return redirect()->route('admin.events.show', $event)->with('status', 'Event added for review.');
    }

    public function show(Request $request, Event $event): View
    {
        return view('admin.events.show', [
            'event' => $event->load(['category', 'villages', 'villagers.user', 'reviewer']),
            'reviews' => DB::table('event_reviews')->where('event_id', $event->id)->orderByDesc('version')->get(),
            'admin' => $request->attributes->get('admin_identity')['user'],
        ]);
    }

    public function edit(Request $request, Event $event): View
    {
        abort_if($event->status === 'deactivated', 409);

        return view('admin.events.form', [...$this->formData($request), 'event' => $event->load(['villages', 'villagers', 'photos'])]);
    }

    public function update(Request $request, Event $event, AdminContentPhotos $photos, EventTypeSelection $typeSelection): RedirectResponse
    {
        $data = $this->validatedEvent($request, $event);
        $photoData = $photos->validate($request, $event);
        try {
            $removedPaths = DB::transaction(function () use ($event, $data, $request, $photos, $photoData, $typeSelection): array {
                $locked = Event::query()->whereKey($event->id)->lockForUpdate()->firstOrFail();
                abort_unless($locked->version === $request->integer('version') && $locked->status !== 'deactivated', 409, 'This event has changed. Reload it before editing.');
                $data['attributes']['types'] = $typeSelection->types($data['attributes']['types'] ?? [], $data['new_event_type_name']);
                $locked->fill($data['attributes']);
                $locked->forceFill(['status' => 'pending', 'reviewed_by' => null, 'reviewed_at' => null, 'version' => $locked->version + 1])->save();
                $locked->villages()->sync($data['village_ids']);
                $locked->villagers()->sync($data['villager_ids']);
                $removedPaths = $photos->updateExisting($locked->load('photos'), $photoData);
                $photos->save($locked, $photoData);
                Log::info('Event updated for review.', ['event_id' => $locked->id, 'admin_id' => $request->attributes->get('admin_identity')['user']->id, 'version' => $locked->version]);

                return $removedPaths;
            }, 3);
        } catch (\Throwable $exception) {
            $photos->cleanup();
            throw $exception;
        }
        Storage::disk('local')->delete($removedPaths);

        return redirect()->route('admin.events.show', $event)->with('status', 'Event updated and sent for review.');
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

    /** @return array<string, mixed> */
    private function formData(Request $request): array
    {
        return [
            'categories' => Category::query()->active()->whereIn('name', Category::LISTING_NAMES)->orderBy('name')->get(),
            'defaultCategoryId' => Category::query()->active()->where('name', 'Event')->value('id'),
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
        abort_if(array_diff(array_keys($request->except('_token', '_method')), ['name', 'description', 'category_id', 'state_id', 'district_id', 'village_ids', 'villager_ids', 'types', 'new_event_type_name', 'time_mode', 'from_date', 'to_date', 'from_month', 'to_month', 'contact_number', 'email', 'website', 'version', 'youtube_video_url', 'photos', 'remove_photo_ids', 'existing_photo_descriptions']) !== [], 422);
        $data = $request->validate([
            'youtube_video_url' => ['nullable', 'url', 'max:2048', new YouTubeVideoUrl],
            'name' => ['required', 'string', 'max:150'],
            'description' => ['required', 'string', 'max:10000'],
            'category_id' => ['required', 'integer', Rule::exists('categories', 'id')->where('status', 'active')->whereIn('name', Category::LISTING_NAMES)],
            'state_id' => ['required', 'integer', Rule::exists('states', 'id')->where('status', 'active')],
            'district_id' => ['required', 'integer', Rule::exists('districts', 'id')->where('state_id', $request->input('state_id'))->where('status', 'active')],
            'village_ids' => ['required', 'array', 'list', 'min:1'],
            'village_ids.*' => ['required', 'integer', 'distinct', Rule::exists('villages', 'id')->where('state_id', $request->input('state_id'))->where('district_id', $request->input('district_id'))->where('status', 'active')],
            'types' => [Rule::requiredIf(! $request->filled('new_event_type_name')), 'array', 'list'],
            'types.*' => ['required', 'string', 'distinct', Rule::exists('event_types', 'name')->where('status', 'active')],
            'new_event_type_name' => ['nullable', 'string', 'min:2', 'max:100', 'not_regex:/[<>\pC]/u'],
            'time_mode' => ['required', Rule::in(['dates', 'months'])],
            'from_date' => ['required_if:time_mode,dates', 'prohibited_unless:time_mode,dates', 'date_format:Y-m-d', 'before_or_equal:to_date'],
            'to_date' => ['required_if:time_mode,dates', 'prohibited_unless:time_mode,dates', 'date_format:Y-m-d', 'after_or_equal:from_date'],
            'from_month' => ['required_if:time_mode,months', 'prohibited_unless:time_mode,months', 'integer', 'between:1,12'],
            'to_month' => ['required_if:time_mode,months', 'prohibited_unless:time_mode,months', 'integer', 'between:1,12'],
            'contact_number' => ['nullable', 'string', 'regex:/^[+0-9() -]{6,25}$/'],
            'email' => ['nullable', 'email:rfc', 'max:254'],
            'website' => ['nullable', 'url', 'starts_with:http://,https://', 'max:2048'],
            'version' => [$event ? 'required' : 'prohibited', 'integer', 'min:1'],
        ]);

        return [
            'attributes' => [
                ...collect($data)->only(['name', 'description', 'category_id', 'types', 'time_mode', 'contact_number', 'email', 'website', 'youtube_video_url'])->all(),
                'from_date' => $data['time_mode'] === 'dates' ? $data['from_date'] : null,
                'to_date' => $data['time_mode'] === 'dates' ? $data['to_date'] : null,
                'from_month' => $data['time_mode'] === 'months' ? $data['from_month'] : null,
                'to_month' => $data['time_mode'] === 'months' ? $data['to_month'] : null,
            ],
            'village_ids' => $data['village_ids'],
            'villager_ids' => app(AdminVillagerAssignments::class)->validatedIds($request, $data['village_ids']),
            'new_event_type_name' => $data['new_event_type_name'] ?? null,
        ];
    }

    /** @param list<string> $from */
    private function transition(Request $request, Event $event, array $from, string $to): RedirectResponse
    {
        abort_if(array_diff(array_keys($request->except('_token')), ['version']) !== [], 422);
        $request->validate(['version' => ['required', 'integer', 'min:1']]);
        DB::transaction(function () use ($request, $event, $from, $to): void {
            $locked = Event::query()->whereKey($event->id)->lockForUpdate()->firstOrFail();
            abort_unless($locked->version === $request->integer('version') && in_array($locked->status, $from, true), 409, 'This event has changed. Reload it before continuing.');
            if ($to === 'approved') {
                abort_unless(Category::query()->active()->whereKey($locked->category_id)->lockForUpdate()->first(), 409, 'The listing category is inactive.');
                $villages = $locked->villages()->lockForUpdate()->get();
                abort_unless($villages->isNotEmpty() && $villages->every(fn (Village $village): bool => $village->status === 'active'), 409, 'A selected village is inactive.');
                $location = $villages->first();
                abort_unless($location->state_id && $location->district_id
                    && $villages->every(fn (Village $village): bool => $village->state_id === $location->state_id && $village->district_id === $location->district_id), 409, 'Selected villages must share an active district.');
                abort_unless(State::query()->whereKey($location->state_id)->where('status', 'active')->lockForUpdate()->first(), 409, 'The selected state is inactive.');
                abort_unless(District::query()->whereKey($location->district_id)->where('state_id', $location->state_id)->where('status', 'active')->lockForUpdate()->first(), 409, 'The selected district is inactive.');
                abort_unless(EventType::query()->where('status', 'active')->whereIn('name', $locked->types)->count() === count($locked->types), 409, 'A selected event type is inactive.');
            }
            DB::table('event_reviews')->insert([
                'event_id' => $locked->id,
                'version' => $locked->version,
                'decision' => $to,
                'reviewed_by' => $request->attributes->get('admin_identity')['user']->id,
                'created_at' => now(),
            ]);
            $locked->forceFill([
                'status' => $to,
                'version' => $locked->version + 1,
                'reviewed_by' => $to === 'deactivated' ? $locked->reviewed_by : $request->attributes->get('admin_identity')['user']->id,
                'reviewed_at' => $to === 'deactivated' ? $locked->reviewed_at : now(),
                'deactivated_by' => $to === 'deactivated' ? $request->attributes->get('admin_identity')['user']->id : null,
                'deactivated_at' => $to === 'deactivated' ? now() : null,
            ])->save();
            Log::info('Event status changed.', ['event_id' => $locked->id, 'status' => $to, 'admin_id' => $request->attributes->get('admin_identity')['user']->id, 'version' => $locked->version]);
        }, 3);

        return redirect()->route('admin.events.show', $event)->with('status', 'Event '.($to === 'deapproved' ? 'deapproved' : $to).'.');
    }
}
