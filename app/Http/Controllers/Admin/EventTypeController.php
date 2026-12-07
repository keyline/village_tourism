<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Event;
use App\Models\EventType;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Log;
use Illuminate\Validation\Rule;
use Illuminate\View\View;

class EventTypeController extends Controller
{
    public function index(Request $request): View
    {
        $search = trim($request->string('search')->toString());
        $types = EventType::query()
            ->when($search !== '', fn ($query) => $query->where('name', 'like', "%{$search}%"))
            ->orderBy('name')->orderBy('id')->paginate(15)->withQueryString();

        return view('admin.event-types.index', ['types' => $types, 'search' => $search, 'admin' => $request->attributes->get('admin_identity')['user']]);
    }

    public function create(Request $request): View
    {
        return view('admin.event-types.form', ['admin' => $request->attributes->get('admin_identity')['user']]);
    }

    public function store(Request $request): RedirectResponse
    {
        EventType::create($this->validatedType($request));

        return redirect()->route('admin.event-types.index')->with('status', 'Event type added.');
    }

    public function edit(Request $request, EventType $eventType): View
    {
        abort_if($eventType->status !== 'active', 409);

        return view('admin.event-types.form', ['type' => $eventType, 'admin' => $request->attributes->get('admin_identity')['user']]);
    }

    public function update(Request $request, EventType $eventType): RedirectResponse
    {
        abort_if($eventType->status !== 'active', 409);
        $data = $this->validatedType($request, $eventType);
        abort_if($data['name'] !== $eventType->name && Event::query()->whereJsonContains('types', $eventType->name)->exists(), 409, 'This event type is used by an event. Add a new type instead.');
        $eventType->update($data);

        return redirect()->route('admin.event-types.index')->with('status', 'Event type updated.');
    }

    public function disable(Request $request, EventType $eventType): RedirectResponse
    {
        abort_if($request->except(['_token', '_method']) !== [], 422);
        $adminId = $request->attributes->get('admin_identity')['user']->id;
        $updated = EventType::query()->whereKey($eventType->id)->where('status', 'active')->update([
            'status' => 'disabled', 'disabled_at' => now(), 'disabled_by' => $adminId,
        ]);
        abort_if($updated === 0, 409);
        Log::info('Event type disabled.', ['event_type_id' => $eventType->id, 'admin_id' => $adminId]);

        return redirect()->route('admin.event-types.index')->with('status', 'Event type disabled.');
    }

    public function enable(Request $request, EventType $eventType): RedirectResponse
    {
        abort_if($request->except(['_token', '_method']) !== [], 422);
        $updated = EventType::query()->whereKey($eventType->id)->where('status', 'disabled')->update([
            'status' => 'active', 'disabled_at' => null, 'disabled_by' => null,
        ]);
        abort_if($updated === 0, 409);
        Log::info('Event type enabled.', ['event_type_id' => $eventType->id, 'admin_id' => $request->attributes->get('admin_identity')['user']->id]);

        return redirect()->route('admin.event-types.index')->with('status', 'Event type enabled.');
    }

    /** @return array{name: string} */
    private function validatedType(Request $request, ?EventType $eventType = null): array
    {
        abort_if(array_diff(array_keys($request->except(['_token', '_method'])), ['name']) !== [], 422);

        return $request->validate([
            'name' => ['required', 'string', 'min:2', 'max:100', 'not_regex:/[<>\pC]/u', Rule::unique('event_types')->ignore($eventType?->id)],
        ]);
    }
}
