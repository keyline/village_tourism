@extends('admin.layout')
@section('title', isset($tour) ? 'Edit tour' : 'Add tour')
@section('section-key', 'tours')
@section('section-title', 'Tours')
@section('content')
@php
    $selectedVillage = isset($tour) ? $tour->villages->first() : null;
    $selectedState = old('state_id', $selectedVillage?->state_id ?? '');
    $selectedDistrict = old('district_id', $selectedVillage?->district_id ?? '');
@endphp
<x-admin.page-heading :back-url="isset($tour) ? route('admin.tours.show', $tour) : route('admin.tours.index')" back-label="Back to tours">
    <h1>{{ isset($tour) ? 'Edit tour' : 'Add tour' }}</h1><p class="muted">Enter the tour details from the Tour sheet. Approval is a separate review step.</p>
</x-admin.page-heading>
<div class="admin-card admin-card--compact"><form class="form admin-form--compact" method="post" enctype="multipart/form-data" action="{{ isset($tour) ? route('admin.tours.update', $tour) : route('admin.tours.store') }}">
    @csrf
    @if ($errors->any())<div class="admin-form-errors" role="alert"><strong>Changes were not saved.</strong> Please correct the highlighted fields below.</div>@endif
    @if (isset($tour)) @method('PUT')<input type="hidden" name="version" value="{{ $tour->version }}"> @endif
    <div class="admin-form-grid">
        <x-admin.form-field name="name" label="Tour name" :value="$tour->name ?? null" maxlength="150" required />
        <div class="admin-form-field"><label for="tour-category">Listing category type</label><select id="tour-category" name="category_id" required><option value="">Select category</option>@foreach ($categories as $category)<option value="{{ $category->id }}" @selected((string) old('category_id', $tour->category_id ?? $defaultCategoryId) === (string) $category->id)>{{ $category->name }}</option>@endforeach</select>@error('category_id')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-field admin-form-full"><label for="tour-short-description">Short description</label><textarea id="tour-short-description" name="short_description" rows="2" maxlength="500" required>{{ old('short_description', $tour->short_description ?? '') }}</textarea>@error('short_description')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-field admin-form-full"><label for="tour-description">Description</label><textarea id="tour-description" name="description" rows="4" maxlength="10000" required>{{ old('description', $tour->description ?? '') }}</textarea>@error('description')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-field"><label for="tour-state">State</label><select id="tour-state" name="state_id" required><option value="">Select state</option>@foreach ($states as $state)<option value="{{ $state->id }}" @selected((string) $selectedState === (string) $state->id)>{{ $state->name }}</option>@endforeach</select>@error('state_id')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-field"><label for="tour-district">District</label><select id="tour-district" name="district_id" required><option value="">Select district</option>@foreach ($districts as $district)<option value="{{ $district->id }}" data-state-id="{{ $district->state_id }}" @selected((string) $selectedDistrict === (string) $district->id)>{{ $district->name }}</option>@endforeach</select>@error('district_id')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-full"><x-admin.multi-select name="village_ids" label="Locations / villages" :options="$villages" :selected="old('village_ids', isset($tour) ? $tour->villages->modelKeys() : [])" placeholder="Select villages" district-select-id="tour-district" :include-coordinates="true" /></div>
        <div class="admin-form-full"><x-admin.multi-select name="villager_ids" label="Villagers (optional)" :options="$villagers" :selected="old('villager_ids', isset($tour) ? $tour->villagers->modelKeys() : [])" placeholder="Select villagers" village-select-name="village_ids" /></div>
        @if (isset($tour) && $tour->source_location)<small class="muted admin-form-full">Excel source location: {{ $tour->source_location }}</small>@endif
        <x-admin.multi-select name="community_ids" label="Communities" :options="$communities" :selected="old('community_ids', isset($tour) ? $tour->communities->modelKeys() : [])" placeholder="Select communities" create-name="new_community_name" :create-value="old('new_community_name')" :create-maxlength="150" />
        <x-admin.multi-select name="types" label="Type" :options="$types" :selected="old('types', $tour->types ?? [])" placeholder="Select tour types" create-name="new_tour_type_name" :create-value="old('new_tour_type_name')" :create-maxlength="100" />
        <div id="tour-coordinate-village-field" class="admin-form-field admin-form-full" hidden><label for="tour-coordinate-village">Village to use for coordinates</label><select id="tour-coordinate-village"></select><small>Choose the village where this tour starts or takes place. This selection is used only for the coordinate lookup.</small></div>
        <div class="admin-form-field"><label for="tour-latitude">Latitude</label><input id="tour-latitude" type="number" name="latitude" min="-90" max="90" step="any" value="{{ old('latitude', $tour->latitude ?? '') }}" placeholder="e.g. 19.161232">@error('latitude')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-field"><label for="tour-longitude">Longitude</label><input id="tour-longitude" type="number" name="longitude" min="-180" max="180" step="any" value="{{ old('longitude', $tour->longitude ?? '') }}" placeholder="e.g. 82.343855">@error('longitude')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-field admin-form-full"><div class="village-map-actions"><button id="tour-geocode" class="button secondary" type="button" data-url="{{ route('admin.tours.geocode') }}">Fetch coordinates</button><a id="tour-map-link" class="button secondary" href="https://www.google.com/maps" target="_blank" rel="noopener noreferrer">Find in Google Maps ↗</a></div><small id="tour-geocode-status" role="status" aria-live="polite">Enter the tour name and select its state, district, and village.</small></div>
        <div id="tour-map-picker" class="village-map-picker admin-form-full" data-url="{{ route('admin.villages.map') }}" hidden>
            <p>Google could not verify the tour's exact point. Click its location on the map to fill the coordinates.</p>
            <div class="village-map-controls" aria-label="Map controls">
                <button type="button" data-map-pan="north" aria-label="Pan north">↑</button><button type="button" data-map-pan="west" aria-label="Pan west">←</button><button type="button" data-map-pan="south" aria-label="Pan south">↓</button><button type="button" data-map-pan="east" aria-label="Pan east">→</button><button type="button" data-map-zoom="in" aria-label="Zoom in">+</button><button type="button" data-map-zoom="out" aria-label="Zoom out">−</button>
            </div>
            <div class="village-map-image-wrap"><img id="tour-map-image" alt="Google map for selecting the tour's exact coordinates" width="600" height="400" draggable="false"><span id="tour-map-marker" aria-hidden="true" hidden></span></div>
        </div>
        <div class="admin-form-full">@include('admin.partials.content-photos-form', ['record' => $tour ?? null, 'photoRoute' => 'admin.tours.photos.show'])</div>
        <div class="admin-form-full"><x-admin.form-field name="youtube_video_url" label="YouTube video link (optional)" type="url" :value="$tour->youtube_video_url ?? null" maxlength="2048" placeholder="https://www.youtube.com/watch?v=..." /></div>
    </div>
    <div class="actions admin-form-actions"><a class="button secondary" href="{{ route('admin.tours.index') }}">Cancel</a><button class="button" type="submit">{{ isset($tour) ? 'Save changes' : 'Add tour' }}</button></div>
</form></div>
<script>
(() => {
    const name = document.getElementById('field-name');
    const state = document.getElementById('tour-state');
    const district = document.getElementById('tour-district');
    const mapLink = document.getElementById('tour-map-link');
    const villageChoiceField = document.getElementById('tour-coordinate-village-field');
    const villageChoice = document.getElementById('tour-coordinate-village');
    const latitude = document.getElementById('tour-latitude');
    const longitude = document.getElementById('tour-longitude');
    const geocodeButton = document.getElementById('tour-geocode');
    const geocodeStatus = document.getElementById('tour-geocode-status');
    const mapPicker = document.getElementById('tour-map-picker');
    const mapImage = document.getElementById('tour-map-image');
    const mapMarker = document.getElementById('tour-map-marker');
    let lookupTimer;
    let lookupController;
    let lookupVersion = 0;
    let manuallyEdited = false;
    let mapCenter;
    let selectedPoint;
    let mapZoom = 13;
    const selectedVillages = () => [...document.querySelectorAll('input[name="village_ids[]"]:checked')].map(input => {
        const option = input.closest('label');
        return { id: input.value, name: option.querySelector('span').textContent.trim(), latitude: option.dataset.latitude, longitude: option.dataset.longitude };
    });
    const syncCoordinateVillage = () => {
        const villages = selectedVillages();
        const previous = villageChoice.value;
        villageChoice.replaceChildren();
        if (villages.length > 1) villageChoice.add(new Option('Select village for coordinates', ''));
        villages.forEach(village => villageChoice.add(new Option(village.name, village.id)));
        villageChoice.value = villages.some(village => village.id === previous) ? previous : villages.length === 1 ? villages[0].id : '';
        villageChoiceField.hidden = villages.length < 2;
    };
    const updateDistricts = () => {
        [...district.options].forEach(option => { if (option.value) option.hidden = option.dataset.stateId !== state.value; });
        if (district.selectedOptions[0]?.hidden) district.value = '';
        district.disabled = !state.value;
        district.dispatchEvent(new Event('change'));
    };
    const updateLink = () => {
        const villageName = villageChoice.selectedOptions[0]?.textContent || '';
        const districtName = district.value ? district.selectedOptions[0]?.textContent : '';
        const stateName = state.value ? state.selectedOptions[0]?.textContent : '';
        const query = [name.value, villageName, districtName, stateName, 'India'].filter(Boolean).join(', ');
        mapLink.href = 'https://www.google.com/maps/search/?api=1&query=' + encodeURIComponent(query);
    };
    const worldSize = () => 256 * 2 ** mapZoom;
    const project = (lat, lng) => {
        const safeLatitude = Math.max(-85.05112878, Math.min(85.05112878, lat));
        const radians = safeLatitude * Math.PI / 180;
        return { x: (lng + 180) / 360 * worldSize(), y: (1 - Math.log(Math.tan(radians) + 1 / Math.cos(radians)) / Math.PI) / 2 * worldSize() };
    };
    const unproject = (x, y) => ({ lat: Math.atan(Math.sinh(Math.PI * (1 - 2 * y / worldSize()))) * 180 / Math.PI, lng: (x / worldSize() * 360 + 540) % 360 - 180 });
    const positionMarker = () => {
        if (!selectedPoint || !mapCenter) { mapMarker.hidden = true; return; }
        const point = project(selectedPoint.lat, selectedPoint.lng);
        const center = project(mapCenter.lat, mapCenter.lng);
        const x = 50 + (point.x - center.x) / 600 * 100;
        const y = 50 + (point.y - center.y) / 400 * 100;
        mapMarker.hidden = x < 0 || x > 100 || y < 0 || y > 100;
        mapMarker.style.left = x + '%';
        mapMarker.style.top = y + '%';
    };
    const renderMap = () => {
        if (!mapCenter) return;
        mapPicker.hidden = false;
        mapImage.src = mapPicker.dataset.url + '?' + new URLSearchParams({ latitude: mapCenter.lat, longitude: mapCenter.lng, zoom: mapZoom });
        positionMarker();
    };
    mapImage.addEventListener('click', event => {
        if (!mapCenter) return;
        const rect = mapImage.getBoundingClientRect();
        const center = project(mapCenter.lat, mapCenter.lng);
        selectedPoint = unproject(center.x + (event.clientX - rect.left - rect.width / 2) * 600 / rect.width, center.y + (event.clientY - rect.top - rect.height / 2) * 400 / rect.height);
        latitude.value = selectedPoint.lat.toFixed(7);
        longitude.value = selectedPoint.lng.toFixed(7);
        manuallyEdited = true;
        positionMarker();
        geocodeStatus.textContent = 'Map point selected. Check the pin before saving.';
    });
    mapImage.addEventListener('error', () => { geocodeStatus.textContent = 'Map image is unavailable. Open Google Maps or enter coordinates manually.'; });
    mapPicker.querySelectorAll('[data-map-pan]').forEach(button => button.addEventListener('click', () => {
        const center = project(mapCenter.lat, mapCenter.lng);
        const moves = { north: [0, -150], south: [0, 150], west: [-150, 0], east: [150, 0] };
        const [dx, dy] = moves[button.dataset.mapPan];
        mapCenter = unproject(center.x + dx, center.y + dy);
        renderMap();
    }));
    mapPicker.querySelectorAll('[data-map-zoom]').forEach(button => button.addEventListener('click', () => {
        mapZoom = Math.max(5, Math.min(19, mapZoom + (button.dataset.mapZoom === 'in' ? 1 : -1)));
        renderMap();
    }));
    const lookup = async (force = false) => {
        if (!name.value.trim() || !state.value || !district.value || !villageChoice.value || (!force && manuallyEdited)) return;
        lookupController?.abort();
        lookupController = new AbortController();
        const version = ++lookupVersion;
        const params = new URLSearchParams({ name: name.value.trim(), state_id: state.value, district_id: district.value, village_id: villageChoice.value });
        geocodeButton.disabled = true;
        geocodeStatus.textContent = 'Looking up coordinates…';
        try {
            const response = await fetch(geocodeButton.dataset.url + '?' + params, { signal: lookupController.signal, headers: { Accept: 'application/json' }, credentials: 'same-origin' });
            const result = await response.json();
            if (version !== lookupVersion) return;
            if (!response.ok) { geocodeStatus.textContent = result.message || 'Coordinates could not be found. Enter them manually.'; return; }
            mapCenter = { lat: Number(result.latitude), lng: Number(result.longitude) };
            mapZoom = result.exact ? 15 : 13;
            selectedPoint = result.exact || result.source === 'village' ? mapCenter : null;
            renderMap();
            if (result.exact) {
                latitude.value = result.latitude;
                longitude.value = result.longitude;
                manuallyEdited = false;
                geocodeStatus.textContent = 'Coordinates found for ' + result.formatted_address + '. Check the pin before saving.';
            } else if (result.source === 'village') {
                latitude.value = result.latitude;
                longitude.value = result.longitude;
                geocodeStatus.textContent = 'Using coordinates from Village Master for ' + result.formatted_address + '. Adjust the pin if the tour starts elsewhere.';
            } else {
                geocodeStatus.textContent = 'Tour location is not verified by Google. Map centered near ' + result.formatted_address + '. Click the tour’s exact point.';
            }
        } catch (error) {
            if (error.name !== 'AbortError') geocodeStatus.textContent = 'Lookup unavailable. Enter coordinates manually or try again.';
        } finally {
            if (version === lookupVersion) geocodeButton.disabled = false;
        }
    };
    const locationChanged = () => {
        clearTimeout(lookupTimer);
        lookupController?.abort();
        lookupVersion++;
        geocodeButton.disabled = false;
        latitude.value = '';
        longitude.value = '';
        mapPicker.hidden = true;
        mapCenter = null;
        selectedPoint = null;
        manuallyEdited = false;
        const selectedVillage = selectedVillages().find(village => village.id === villageChoice.value);
        if (selectedVillage?.latitude && selectedVillage?.longitude) {
            latitude.value = selectedVillage.latitude;
            longitude.value = selectedVillage.longitude;
            geocodeStatus.textContent = 'Using ' + selectedVillage.name + ' coordinates from Village Master. Adjust them if this tour starts elsewhere.';
        } else {
            geocodeStatus.textContent = villageChoice.value ? 'Looking up the selected tour location.' : 'Select one village to use for coordinates.';
        }
        updateLink();
        if (name.value.trim() && state.value && district.value && villageChoice.value) lookupTimer = setTimeout(() => lookup(), 650);
    };
    updateDistricts();
    syncCoordinateVillage();
    updateLink();
    if (!latitude.value && !longitude.value && villageChoice.value) locationChanged();
    name.addEventListener('input', locationChanged);
    state.addEventListener('change', updateDistricts);
    district.addEventListener('change', () => queueMicrotask(() => { syncCoordinateVillage(); locationChanged(); }));
    document.querySelectorAll('input[name="village_ids[]"]').forEach(input => input.addEventListener('change', () => { syncCoordinateVillage(); locationChanged(); }));
    villageChoice.addEventListener('change', locationChanged);
    [latitude, longitude].forEach(input => input.addEventListener('input', () => { manuallyEdited = true; clearTimeout(lookupTimer); lookupController?.abort(); lookupVersion++; geocodeButton.disabled = false; selectedPoint = latitude.value && longitude.value ? { lat: Number(latitude.value), lng: Number(longitude.value) } : null; positionMarker(); }));
    geocodeButton.addEventListener('click', () => lookup(true));
})();
</script>
@endsection
