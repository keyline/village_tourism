@extends('admin.layout')
@section('title', 'Add announcement')
@section('section-key', 'announcements')
@section('section-title', 'Announcements')
@section('content')
<x-admin.page-heading :back-url="route('admin.announcements.index')" back-label="Back to announcements">
    <h1>Add announcement</h1>
    <p class="muted">Publish an in-app message now or during a scheduled date range. Phone push can be connected later.</p>
</x-admin.page-heading>
<div class="admin-card admin-card--compact">
    <form class="form admin-form--compact" method="post" action="{{ route('admin.announcements.store') }}">
        @csrf
        @if ($errors->any())<div class="admin-form-errors" role="alert"><strong>Announcement was not saved.</strong> Correct the fields below.</div>@endif
        <div class="admin-form-grid">
            <div class="admin-form-field admin-form-full"><label for="announcement-title">Notification Title</label><input id="announcement-title" name="title" type="text" maxlength="150" value="{{ old('title') }}" required>@error('title')<p role="alert">{{ $message }}</p>@enderror</div>
            <div class="admin-form-field admin-form-full"><label for="announcement-message">Notification Message</label><textarea id="announcement-message" name="message" rows="5" maxlength="5000" required>{{ old('message') }}</textarea>@error('message')<p role="alert">{{ $message }}</p>@enderror</div>
            <div class="admin-form-field"><label for="announcement-state">State</label><select id="announcement-state" name="state_id"><option value="">Select state</option>@foreach ($states as $state)<option value="{{ $state->id }}" @selected((string) old('state_id') === (string) $state->id)>{{ $state->name }}</option>@endforeach</select>@error('state_id')<p role="alert">{{ $message }}</p>@enderror</div>
            <div class="admin-form-field"><label for="announcement-district">District</label><select id="announcement-district" name="district_id"><option value="">Select district</option>@foreach ($districts as $district)<option value="{{ $district->id }}" data-state-id="{{ $district->state_id }}" @selected((string) old('district_id') === (string) $district->id)>{{ $district->name }}</option>@endforeach</select>@error('district_id')<p role="alert">{{ $message }}</p>@enderror</div>
            <div class="admin-form-full"><x-admin.multi-select name="village_ids" label="Village / Location" :options="$villages" :selected="old('village_ids', [])" placeholder="Select villages" district-select-id="announcement-district" /></div>
            <div class="admin-form-field"><label for="announcement-event">Event (optional)</label><select id="announcement-event" name="event_id"><option value="">Select event</option>@foreach ($events as $event)<option value="{{ $event->id }}" data-village-ids="{{ implode(',', $event->villages->modelKeys()) }}" @selected((string) old('event_id') === (string) $event->id)>{{ $event->name }}</option>@endforeach</select>@error('event_id')<p role="alert">{{ $message }}</p>@enderror</div>
            <div class="admin-form-field"><label for="announcement-priority">Notification Priority</label><select id="announcement-priority" name="priority" required><option value="normal" @selected(old('priority', 'normal') === 'normal')>Normal</option><option value="high" @selected(old('priority') === 'high')>High (urgent updates only)</option></select>@error('priority')<p role="alert">{{ $message }}</p>@enderror</div>
            <div class="admin-form-full" id="announcement-audience"><x-admin.multi-select name="target_audiences" label="Target Audience" :options="$audiences" :selected="old('target_audiences', ['all_users'])" placeholder="Select audiences" /></div>
            <div class="admin-form-full" id="announcement-selected-villagers"><x-admin.multi-select name="selected_villager_ids" label="Selected Users" :options="$villagers" :selected="old('selected_villager_ids', [])" placeholder="Select enterprises from the chosen villages" village-select-name="village_ids" /></div>
            <div class="admin-form-field"><label for="announcement-sending-type">Sending Type</label><select id="announcement-sending-type" name="sending_type" required><option value="send_now" @selected(old('sending_type', 'send_now') === 'send_now')>Send Now</option><option value="schedule_later" @selected(old('sending_type') === 'schedule_later')>Schedule for Later</option></select>@error('sending_type')<p role="alert">{{ $message }}</p>@enderror</div>
            <div class="admin-form-field" id="announcement-from-field"><label for="announcement-from">From Date</label><input id="announcement-from" name="from_date" type="date" min="{{ now('Asia/Kolkata')->addDay()->toDateString() }}" value="{{ old('from_date') }}">@error('from_date')<p role="alert">{{ $message }}</p>@enderror</div>
            <div class="admin-form-field" id="announcement-to-field"><label for="announcement-to">To Date</label><input id="announcement-to" name="to_date" type="date" value="{{ old('to_date') }}">@error('to_date')<p role="alert">{{ $message }}</p>@enderror</div>
            <div class="admin-form-field"><label for="announcement-expiry">Notification Expiry Date &amp; Time</label><input id="announcement-expiry" name="expires_at" type="datetime-local" value="{{ old('expires_at') }}" required><small>Times use India Standard Time. For scheduled announcements, expiry must be after the To Date.</small>@error('expires_at')<p role="alert">{{ $message }}</p>@enderror</div>
        </div>
        <div class="actions admin-form-actions"><a class="button secondary" href="{{ route('admin.announcements.index') }}">Cancel</a><button class="button" type="submit">Save announcement</button></div>
    </form>
</div>
<script>
(() => {
    const state = document.getElementById('announcement-state');
    const district = document.getElementById('announcement-district');
    const audience = document.getElementById('announcement-audience');
    const eventSelect = document.getElementById('announcement-event');
    const selectedVillagers = document.getElementById('announcement-selected-villagers');
    const sendingType = document.getElementById('announcement-sending-type');
    const fromField = document.getElementById('announcement-from-field');
    const toField = document.getElementById('announcement-to-field');
    const from = document.getElementById('announcement-from');
    const to = document.getElementById('announcement-to');
    const villageInputs = [...document.querySelectorAll('input[name="village_ids[]"]')];
    const selectedVillagerSelect = selectedVillagers.querySelector('[data-multi-select]');
    const updateDistricts = () => {
        [...district.options].forEach(option => { if (option.value) option.hidden = option.dataset.stateId !== state.value; });
        if (district.selectedOptions[0]?.hidden) district.value = '';
        district.disabled = !state.value;
        district.dispatchEvent(new Event('change'));
    };
    const updateEvents = () => {
        const villageIds = villageInputs.filter(input => input.checked && !input.disabled).map(input => input.value);
        [...eventSelect.options].forEach(option => {
            if (!option.value) return;
            const matches = option.dataset.villageIds.split(',').some(id => villageIds.includes(id));
            option.hidden = !matches;
            option.disabled = !matches;
        });
        if (eventSelect.selectedOptions[0]?.disabled) eventSelect.value = '';
        eventSelect.disabled = villageIds.length === 0;
    };
    const updateAudience = () => {
        const individuallySelected = [...audience.querySelectorAll('input[name="target_audiences[]"]:checked')].some(input => input.value === 'selected_users');
        selectedVillagers.hidden = !individuallySelected;
        selectedVillagers.querySelectorAll('input[name="selected_villager_ids[]"]').forEach(input => { input.disabled = !individuallySelected; });
        selectedVillagerSelect.dispatchEvent(new Event('refresh'));
    };
    const updateTiming = () => {
        const scheduled = sendingType.value === 'schedule_later';
        fromField.hidden = !scheduled;
        toField.hidden = !scheduled;
        from.disabled = !scheduled;
        to.disabled = !scheduled;
        from.required = scheduled;
        to.required = scheduled;
    };
    state.addEventListener('change', updateDistricts);
    district.addEventListener('change', () => queueMicrotask(() => {
        updateEvents();
        selectedVillagerSelect.dispatchEvent(new Event('refresh'));
    }));
    villageInputs.forEach(input => input.addEventListener('change', () => queueMicrotask(updateEvents)));
    audience.addEventListener('change', updateAudience);
    sendingType.addEventListener('change', updateTiming);
    updateDistricts();
    queueMicrotask(updateEvents);
    document.addEventListener('DOMContentLoaded', updateEvents);
    updateAudience();
    updateTiming();
})();
</script>
<style>#announcement-selected-villagers[hidden],#announcement-from-field[hidden],#announcement-to-field[hidden]{display:none}</style>
@endsection
