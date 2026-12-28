@extends('admin.layout')
@section('title', isset($village) ? 'Edit village' : 'Add village')
@section('section-key', 'villages')
@section('section-title', 'Village')
@section('content')
@php
    $selectedState = old('state_id', $village->state_id ?? '');
    $selectedDistrict = old('district_id', $village->district_id ?? '');
    $selectedTaluka = old('taluka_id', $village->taluka_id ?? '');
    $selectedAirports = old('airport_ids', isset($village) ? $village->airports->modelKeys() : []);
    $selectedStations = old('rail_station_ids', isset($village) ? $village->railStations->modelKeys() : []);
@endphp
<x-admin.page-heading :back-url="route('admin.villages.index')" back-label="Back to villages">
    <h1>{{ isset($village) ? 'Edit village' : 'Add village' }}</h1><p class="muted">Set the location, travel connections and map coordinates.</p>
</x-admin.page-heading>
<div class="admin-card admin-card--compact"><form class="form admin-form--compact" method="post" action="{{ isset($village) ? route('admin.villages.update', $village) : route('admin.villages.store') }}">
    @csrf
    @if (isset($village)) @method('PUT') <x-admin.master-version :record="$village" /> @endif
    <section class="village-form-section"><div class="village-section-heading"><span>01</span><div><h2>Location</h2><p>Choose the administrative area, then enter the place name.</p></div></div>
        <div class="village-form-grid">
            <div class="admin-form-field"><label for="village-state">State *</label><select id="village-state" name="state_id" required><option value="">Select state</option>@foreach ($states as $state)<option value="{{ $state->id }}" @selected((string) $selectedState === (string) $state->id)>{{ $state->name }}</option>@endforeach</select>@error('state_id')<p role="alert">{{ $message }}</p>@enderror</div>
            <div class="admin-form-field"><label for="village-district">District *</label><select id="village-district" name="district_id" required><option value="">Select district</option>@foreach ($districts as $district)<option value="{{ $district->id }}" data-state="{{ $district->state_id }}" @selected((string) $selectedDistrict === (string) $district->id)>{{ $district->name }}</option>@endforeach</select>@error('district_id')<p role="alert">{{ $message }}</p>@enderror</div>
            <div class="admin-form-field"><label for="village-taluka">Taluka</label><select id="village-taluka" name="taluka_id"><option value="">Select taluka</option>@foreach ($talukas as $taluka)<option value="{{ $taluka->id }}" data-state="{{ $taluka->state_id }}" data-district="{{ $taluka->district_id }}" @selected((string) $selectedTaluka === (string) $taluka->id)>{{ $taluka->name }}</option>@endforeach</select>@error('taluka_id')<p role="alert">{{ $message }}</p>@enderror</div>
            <div class="admin-form-field"><label for="village-type">Type *</label><select id="village-type" name="location_type" required><option value="">Select town or village</option>@foreach (['Town', 'Village'] as $type)<option value="{{ $type }}" @selected(old('location_type', $village->location_type ?? '') === $type)>{{ $type }}</option>@endforeach</select>@error('location_type')<p role="alert">{{ $message }}</p>@enderror</div>
            <div class="village-form-full"><x-admin.form-field name="name" label="Location / village name *" :value="$village->name ?? null" maxlength="255" required /></div>
        </div>
    </section>
    <section class="village-form-section"><div class="village-section-heading"><span>02</span><div><h2>Travel connections</h2><p>Search and select every applicable airport and railway station.</p></div></div>
        <div class="village-form-grid">
            <x-admin.multi-select name="airport_ids" label="Nearest airports" :options="$airports" :selected="$selectedAirports" placeholder="Search and select airports" />
            <x-admin.multi-select name="rail_station_ids" label="Nearest railway stations" :options="$railStations" :selected="$selectedStations" placeholder="Search and select stations" />
            <div class="admin-form-field"><label for="village-hq">Nearest HQ</label><select id="village-hq" name="headquarter_id"><option value="">Select headquarter</option>@foreach ($headquarters as $headquarter)<option value="{{ $headquarter->id }}" data-state="{{ $headquarter->state_id }}" @selected((string) old('headquarter_id', $village->headquarter_id ?? '') === (string) $headquarter->id)>{{ $headquarter->name }}</option>@endforeach</select>@error('headquarter_id')<p role="alert">{{ $message }}</p>@enderror</div>
            <div class="admin-form-field"><label for="village-distance">Distance from HQ (km)</label><input id="village-distance" type="number" name="hq_distance_km" min="0" max="999999.99" step="0.01" value="{{ old('hq_distance_km', $village->hq_distance_km ?? '') }}" placeholder="e.g. 25" data-distance-url="{{ route('admin.villages.hq-distance') }}"><small id="village-distance-status" role="status" aria-live="polite">Select an HQ and enter a village name or coordinates to calculate driving distance.</small>@error('hq_distance_km')<p role="alert">{{ $message }}</p>@enderror</div>
        </div>
    </section>
    <section class="village-form-section"><div class="village-section-heading"><span>03</span><div><h2>Map coordinates</h2><p>Coordinates are looked up from the selected location. Check the result before saving.</p></div></div>
        <div class="village-map-actions"><button id="village-geocode" class="button secondary" type="button" data-url="{{ route('admin.villages.geocode') }}">Fetch coordinates</button><span id="village-geocode-status" role="status" aria-live="polite">Enter a village name and choose its state and district.</span></div>
        <div class="village-map-actions"><button id="village-map-open" class="button secondary" type="button" data-center-url="{{ route('admin.villages.map-center') }}" aria-controls="village-map-picker" aria-expanded="false">Find in Google Maps</button><span>Open the map, then click the village's location to fill both coordinates.</span></div>
        <div class="village-form-grid">
            <div class="admin-form-field"><label for="village-latitude">Latitude</label><input id="village-latitude" type="number" name="latitude" min="-90" max="90" step="any" value="{{ old('latitude', $village->latitude ?? '') }}" placeholder="e.g. 21.932234">@error('latitude')<p role="alert">{{ $message }}</p>@enderror</div>
            <div class="admin-form-field"><label for="village-longitude">Longitude</label><input id="village-longitude" type="number" name="longitude" min="-180" max="180" step="any" value="{{ old('longitude', $village->longitude ?? '') }}" placeholder="e.g. 86.751694">@error('longitude')<p role="alert">{{ $message }}</p>@enderror</div>
        </div>
        <div id="village-map-picker" class="village-map-picker" data-url="{{ route('admin.villages.map') }}" role="region" aria-label="Choose village coordinates on Google map" hidden>
            <p>Click the village's location on the map to fill Latitude and Longitude. Use the arrows and zoom controls to find it. Check the point before saving.</p>
            <p id="village-map-selection-status" role="status" aria-live="polite"></p>
            <div class="village-map-controls" aria-label="Map controls">
                <button id="village-map-close" type="button">Close map</button>
                <button type="button" data-map-pan="north" aria-label="Pan north">↑</button>
                <button type="button" data-map-pan="west" aria-label="Pan west">←</button>
                <button type="button" data-map-pan="south" aria-label="Pan south">↓</button>
                <button type="button" data-map-pan="east" aria-label="Pan east">→</button>
                <button type="button" data-map-zoom="in" aria-label="Zoom in">+</button>
                <button type="button" data-map-zoom="out" aria-label="Zoom out">−</button>
            </div>
            <div class="village-map-image-wrap"><img id="village-map-image" alt="Google map for selecting the village's exact coordinates" width="600" height="400" draggable="false"><span id="village-map-marker" aria-hidden="true" hidden></span></div>
        </div>
    </section>
    <section class="village-form-section"><div class="village-section-heading"><span>04</span><div><h2>About this location</h2><p>Describe the community and visitor experience.</p></div></div>
        <div class="village-form-grid"><div class="admin-form-field village-form-full"><label for="village-community">Community</label><select id="village-community" name="community_id"><option value="">Select community</option>@foreach ($communities as $community)<option value="{{ $community->id }}" @selected((string) old('community_id', $village->community_id ?? '') === (string) $community->id)>{{ $community->name }}</option>@endforeach</select>@if (isset($village) && filled($village->community))<small>Imported source: {{ $village->community }}</small>@endif @error('community_id')<p role="alert">{{ $message }}</p>@enderror</div>
            <div class="admin-form-field village-form-full"><label for="village-short-description">Short description</label><textarea id="village-short-description" name="short_description" rows="2" maxlength="500">{{ old('short_description', $village->short_description ?? '') }}</textarea>@error('short_description')<p role="alert">{{ $message }}</p>@enderror</div>
            <div class="admin-form-field village-form-full"><label for="village-description">Description</label><textarea id="village-description" name="description" rows="4" maxlength="10000">{{ old('description', $village->description ?? '') }}</textarea>@error('description')<p role="alert">{{ $message }}</p>@enderror</div>
        </div>
    </section>
    <div class="actions admin-form-actions"><a class="button secondary" href="{{ route('admin.villages.index') }}">Cancel</a><button class="button" type="submit">{{ isset($village) ? 'Save changes' : 'Add village' }}</button></div>
</form></div>
<script>
(() => {
    const state = document.getElementById('village-state');
    const district = document.getElementById('village-district');
    const taluka = document.getElementById('village-taluka');
    const name = document.getElementById('field-name');
    const mapButton = document.getElementById('village-map-open');
    const mapClose = document.getElementById('village-map-close');
    const mapSelectionStatus = document.getElementById('village-map-selection-status');
    const geocodeButton = document.getElementById('village-geocode');
    const geocodeStatus = document.getElementById('village-geocode-status');
    const latitude = document.getElementById('village-latitude');
    const longitude = document.getElementById('village-longitude');
    const headquarter = document.getElementById('village-hq');
    const distance = document.getElementById('village-distance');
    const distanceStatus = document.getElementById('village-distance-status');
    const mapPicker = document.getElementById('village-map-picker');
    const mapImage = document.getElementById('village-map-image');
    const mapMarker = document.getElementById('village-map-marker');
    let mapCenter;
    let selectedPoint;
    let mapZoom = 13;
    let centerController;
    let centerVersion = 0;
    let lookupTimer;
    let lookupController;
    let lookupVersion = 0;
    let manuallyEdited = false;
    let distanceTimer;
    let distanceController;
    let distanceVersion = 0;
    const scheduleDistance = () => {
        clearTimeout(distanceTimer);
        distanceController?.abort();
        const version = ++distanceVersion;
        distance.value = '';
        const lat = Number(latitude.value);
        const lng = Number(longitude.value);
        const hasCoordinates = latitude.value !== '' && longitude.value !== '';
        if (!headquarter.value || !state.value || !district.value || (!hasCoordinates && !name?.value.trim()) || (hasCoordinates && (!Number.isFinite(lat) || !Number.isFinite(lng) || Math.abs(lat) > 90 || Math.abs(lng) > 180))) {
            distanceStatus.textContent = 'Select an HQ and enter a village name or coordinates to calculate driving distance.';
            return;
        }
        distanceStatus.textContent = 'Calculating driving distance…';
        distanceTimer = setTimeout(async () => {
            distanceController = new AbortController();
            const params = new URLSearchParams({ headquarter_id: headquarter.value, state_id: state.value, district_id: district.value, name: name.value.trim() });
            if (taluka.value) params.set('taluka_id', taluka.value);
            if (hasCoordinates) { params.set('latitude', latitude.value); params.set('longitude', longitude.value); }
            try {
                const response = await fetch(distance.dataset.distanceUrl + '?' + params, { signal: distanceController.signal, headers: { Accept: 'application/json' }, credentials: 'same-origin' });
                const result = await response.json();
                if (version !== distanceVersion) return;
                if (!response.ok) { distanceStatus.textContent = result.message || 'Distance could not be calculated. Enter it manually.'; return; }
                if (!hasCoordinates && !latitude.value && !longitude.value) {
                    latitude.value = result.latitude;
                    longitude.value = result.longitude;
                }
                distance.value = Number(result.distance_km).toFixed(2);
                distanceStatus.textContent = 'Driving distance calculated from the selected HQ to the village map point.';
            } catch (error) {
                if (error.name !== 'AbortError') distanceStatus.textContent = 'Distance lookup is unavailable. Enter it manually or try again.';
            }
        }, hasCoordinates ? 650 : 1100);
    };
    const updateOptions = (select, allowed) => {
        Array.from(select.options).forEach(option => { if (option.value) option.hidden = !allowed(option); });
        if (select.selectedOptions[0]?.hidden) select.value = '';
        select.disabled = !Array.from(select.options).some(option => option.value && !option.hidden);
    };
    const closeMap = () => {
        centerController?.abort();
        centerVersion++;
        lookupController?.abort();
        lookupVersion++;
        geocodeButton.disabled = false;
        mapPicker.hidden = true;
        mapButton.setAttribute('aria-expanded', 'false');
        mapButton.textContent = 'Find in Google Maps';
    };
    const worldSize = () => 256 * 2 ** mapZoom;
    const project = (lat, lng) => {
        const safeLatitude = Math.max(-85.05112878, Math.min(85.05112878, lat));
        const radians = safeLatitude * Math.PI / 180;
        return { x: (lng + 180) / 360 * worldSize(), y: (1 - Math.log(Math.tan(radians) + 1 / Math.cos(radians)) / Math.PI) / 2 * worldSize() };
    };
    const unproject = (x, y) => ({
        lat: Math.atan(Math.sinh(Math.PI * (1 - 2 * y / worldSize()))) * 180 / Math.PI,
        lng: ((x / worldSize() * 360) % 360 + 360) % 360 - 180,
    });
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
        mapButton.setAttribute('aria-expanded', 'true');
        mapButton.textContent = 'Close Google map';
        const params = new URLSearchParams({ latitude: mapCenter.lat, longitude: mapCenter.lng, zoom: mapZoom });
        mapImage.src = mapPicker.dataset.url + '?' + params;
        positionMarker();
    };
    const openMap = async () => {
        if (!mapPicker.hidden) { closeMap(); return; }
        if (!state.value || !district.value) {
            geocodeStatus.textContent = 'Select a state and district before opening the map.';
            (!state.value ? state : district).focus();
            return;
        }
        lookupController?.abort();
        lookupVersion++;
        clearTimeout(lookupTimer);
        geocodeButton.disabled = false;
        mapPicker.hidden = false;
        mapButton.setAttribute('aria-expanded', 'true');
        mapButton.textContent = 'Close Google map';
        mapSelectionStatus.textContent = 'Loading the selected area…';
        mapPicker.scrollIntoView({ behavior: 'smooth', block: 'nearest' });
        const enteredLatitude = Number(latitude.value);
        const enteredLongitude = Number(longitude.value);
        if (latitude.value !== '' && longitude.value !== '' && Math.abs(enteredLatitude) <= 90 && Math.abs(enteredLongitude) <= 180) {
            mapCenter = { lat: enteredLatitude, lng: enteredLongitude };
            selectedPoint = mapCenter;
            mapZoom = 15;
            renderMap();
            mapSelectionStatus.textContent = 'Click a point to replace the current coordinates.';
            return;
        }
        if (mapCenter) {
            renderMap();
            mapSelectionStatus.textContent = 'Click the village’s location to fill the coordinate fields.';
            return;
        }
        centerController?.abort();
        centerController = new AbortController();
        const version = ++centerVersion;
        const params = new URLSearchParams({ state_id: state.value, district_id: district.value });
        if (taluka.value) params.set('taluka_id', taluka.value);
        try {
            const response = await fetch(mapButton.dataset.centerUrl + '?' + params, { signal: centerController.signal, headers: { Accept: 'application/json' }, credentials: 'same-origin' });
            const result = await response.json();
            if (version !== centerVersion || mapPicker.hidden) return;
            if (!response.ok) throw new Error(result.message || 'The selected area could not be located.');
            mapCenter = { lat: Number(result.latitude), lng: Number(result.longitude) };
            mapZoom = Number(result.zoom);
            selectedPoint = null;
            renderMap();
            mapSelectionStatus.textContent = result.source === 'nearby_village'
                ? 'Map centered near another village in this district. Find and click the correct point.'
                : 'Map centered on the selected area. Find and click the village’s location.';
        } catch (error) {
            if (error.name === 'AbortError' || version !== centerVersion || mapPicker.hidden) return;
            mapCenter = { lat: 20.5937, lng: 78.9629 };
            mapZoom = 5;
            selectedPoint = null;
            renderMap();
            mapSelectionStatus.textContent = 'The selected area could not be located. Navigate the map to the village, then click its point.';
        }
    };
    mapImage.addEventListener('click', event => {
        if (!mapCenter || !mapImage.complete || !mapImage.naturalWidth) return;
        const rect = mapImage.getBoundingClientRect();
        const center = project(mapCenter.lat, mapCenter.lng);
        selectedPoint = unproject(center.x + (event.clientX - rect.left - rect.width / 2) * 600 / rect.width, center.y + (event.clientY - rect.top - rect.height / 2) * 400 / rect.height);
        latitude.value = selectedPoint.lat.toFixed(7);
        longitude.value = selectedPoint.lng.toFixed(7);
        mapSelectionStatus.textContent = 'Selected coordinates: ' + latitude.value + ', ' + longitude.value + '. The form fields above are filled.';
        scheduleDistance();
        manuallyEdited = true;
        positionMarker();
        geocodeStatus.textContent = 'Map point selected. Check the pin and save the village.';
    });
    mapImage.addEventListener('error', () => { mapSelectionStatus.textContent = 'Google map image is unavailable. Check the Maps API configuration or enter coordinates manually.'; });
    mapPicker.querySelectorAll('[data-map-pan]').forEach(button => button.addEventListener('click', () => {
        if (!mapCenter) return;
        const center = project(mapCenter.lat, mapCenter.lng);
        const moves = { north: [0, -150], south: [0, 150], west: [-150, 0], east: [150, 0] };
        const [dx, dy] = moves[button.dataset.mapPan];
        mapCenter = unproject(center.x + dx, center.y + dy);
        renderMap();
    }));
    mapPicker.querySelectorAll('[data-map-zoom]').forEach(button => button.addEventListener('click', () => {
        if (!mapCenter) return;
        mapZoom = Math.max(5, Math.min(19, mapZoom + (button.dataset.mapZoom === 'in' ? 1 : -1)));
        renderMap();
    }));
    const lookup = async (force = false) => {
        if (!name?.value.trim() || !state.value || !district.value || (!force && manuallyEdited)) return;
        lookupController?.abort();
        lookupController = new AbortController();
        const version = ++lookupVersion;
        const params = new URLSearchParams({ name: name.value.trim(), state_id: state.value, district_id: district.value });
        if (taluka.value) params.set('taluka_id', taluka.value);
        geocodeButton.disabled = true;
        geocodeStatus.textContent = 'Looking up coordinates…';
        try {
            const response = await fetch(geocodeButton.dataset.url + '?' + params, { signal: lookupController.signal, headers: { Accept: 'application/json' }, credentials: 'same-origin' });
            const result = await response.json();
            if (version !== lookupVersion) return;
            if (!response.ok) { geocodeStatus.textContent = result.message || 'Coordinates could not be found. Enter them manually.'; return; }
            mapCenter = { lat: Number(result.latitude), lng: Number(result.longitude) };
            mapZoom = result.exact ? 15 : 13;
            selectedPoint = result.exact ? mapCenter : null;
            renderMap();
            if (result.exact) {
                latitude.value = result.latitude;
                longitude.value = result.longitude;
                scheduleDistance();
                manuallyEdited = false;
                geocodeStatus.textContent = 'Coordinates found for ' + result.formatted_address + '. Check the pin before saving.';
            } else {
                geocodeStatus.textContent = 'Google found only a nearby place: ' + result.formatted_address + '. Click the village’s exact location on the map.';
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
        scheduleDistance();
        closeMap();
        mapCenter = null;
        selectedPoint = null;
        manuallyEdited = false;
        geocodeStatus.textContent = 'Enter a village name and choose its state and district.';
        if (name?.value.trim() && state.value && district.value) lookupTimer = setTimeout(() => lookup(), 650);
    };
    const updateTalukas = () => { updateOptions(taluka, option => option.dataset.district === district.value && option.dataset.state === state.value); locationChanged(); };
    state.addEventListener('change', () => { updateOptions(district, option => option.dataset.state === state.value); updateOptions(headquarter, option => option.dataset.state === state.value); taluka.value = ''; updateTalukas(); });
    district.addEventListener('change', updateTalukas);
    taluka.addEventListener('change', locationChanged);
    name?.addEventListener('input', locationChanged);
    [latitude, longitude].forEach(input => input.addEventListener('input', () => { manuallyEdited = true; clearTimeout(lookupTimer); lookupController?.abort(); lookupVersion++; geocodeButton.disabled = false; selectedPoint = latitude.value && longitude.value ? { lat: Number(latitude.value), lng: Number(longitude.value) } : null; positionMarker(); scheduleDistance(); }));
    headquarter.addEventListener('change', scheduleDistance);
    distance.addEventListener('input', () => { clearTimeout(distanceTimer); distanceController?.abort(); distanceVersion++; distanceStatus.textContent = 'Manual distance entered.'; });
    geocodeButton.addEventListener('click', () => lookup(true));
    mapButton.addEventListener('click', openMap);
    mapClose.addEventListener('click', () => { closeMap(); mapButton.focus(); });
    updateOptions(district, option => option.dataset.state === state.value);
    updateOptions(taluka, option => option.dataset.district === district.value && option.dataset.state === state.value);
    updateOptions(headquarter, option => option.dataset.state === state.value);
    if (headquarter.value && !distance.value && ((latitude.value && longitude.value) || name?.value.trim())) scheduleDistance();
})();
</script>
@endsection
