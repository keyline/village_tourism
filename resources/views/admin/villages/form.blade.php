@extends('admin.layout')
@section('title', isset($village) ? 'Edit village' : 'Add village')
@section('section-key', 'villages')
@section('section-title', 'Village Master')
@section('content')
@php
    $selectedState = old('state_id', $village->state_id ?? '');
    $selectedDistrict = old('district_id', $village->district_id ?? '');
    $selectedTaluka = old('taluka_id', $village->taluka_id ?? '');
    $selectedAirports = old('airport_ids', isset($village) ? $village->airports->modelKeys() : []);
    $selectedStations = old('rail_station_ids', isset($village) ? $village->railStations->modelKeys() : []);
@endphp
<div class="admin-heading admin-heading--form village-heading"><div><h1>{{ isset($village) ? 'Edit village' : 'Add village' }}</h1><p class="muted">Set the location, travel connections and map coordinates.</p></div><a href="{{ route('admin.villages.index') }}">Back to villages</a></div>
<div class="admin-card admin-card--form village-form-card"><form class="form" method="post" action="{{ isset($village) ? route('admin.villages.update', $village) : route('admin.villages.store') }}">
    @csrf
    @if (isset($village)) @method('PUT') @endif
    <section class="village-form-section"><div class="village-section-heading"><span>01</span><div><h2>Location</h2><p>Choose the administrative area, then enter the place name.</p></div></div>
        <div class="village-form-grid">
            <div class="admin-form-field"><label for="village-state">State</label><select id="village-state" name="state_id" required><option value="">Select state</option>@foreach ($states as $state)<option value="{{ $state->id }}" @selected((string) $selectedState === (string) $state->id)>{{ $state->name }}</option>@endforeach</select>@error('state_id')<p role="alert">{{ $message }}</p>@enderror</div>
            <div class="admin-form-field"><label for="village-district">District</label><select id="village-district" name="district_id" required><option value="">Select district</option>@foreach ($districts as $district)<option value="{{ $district->id }}" data-state="{{ $district->state_id }}" @selected((string) $selectedDistrict === (string) $district->id)>{{ $district->name }}</option>@endforeach</select>@error('district_id')<p role="alert">{{ $message }}</p>@enderror</div>
            <div class="admin-form-field"><label for="village-taluka">Taluka</label><select id="village-taluka" name="taluka_id" required><option value="">Select taluka</option>@foreach ($talukas as $taluka)<option value="{{ $taluka->id }}" data-state="{{ $taluka->state_id }}" data-district="{{ $taluka->district_id }}" @selected((string) $selectedTaluka === (string) $taluka->id)>{{ $taluka->name }}</option>@endforeach</select>@error('taluka_id')<p role="alert">{{ $message }}</p>@enderror</div>
            <div class="admin-form-field"><label for="village-type">Type</label><select id="village-type" name="location_type" required><option value="">Select town or village</option>@foreach (['Town', 'Village'] as $type)<option value="{{ $type }}" @selected(old('location_type', $village->location_type ?? '') === $type)>{{ $type }}</option>@endforeach</select>@error('location_type')<p role="alert">{{ $message }}</p>@enderror</div>
            <div class="village-form-full"><x-admin.form-field name="name" label="Location / village name" :value="$village->name ?? null" maxlength="255" required /></div>
        </div>
    </section>
    <section class="village-form-section"><div class="village-section-heading"><span>02</span><div><h2>Travel connections</h2><p>Search and select every applicable airport and railway station.</p></div></div>
        <div class="village-form-grid">
            <x-admin.multi-select name="airport_ids" label="Nearest airports" :options="$airports" :selected="$selectedAirports" placeholder="Search and select airports" />
            <x-admin.multi-select name="rail_station_ids" label="Nearest railway stations" :options="$railStations" :selected="$selectedStations" placeholder="Search and select stations" />
            <div class="admin-form-field"><label for="village-hq">Nearest HQ</label><select id="village-hq" name="headquarter_id"><option value="">Select headquarter</option>@foreach ($headquarters as $headquarter)<option value="{{ $headquarter->id }}" @selected((string) old('headquarter_id', $village->headquarter_id ?? '') === (string) $headquarter->id)>{{ $headquarter->name }}</option>@endforeach</select>@error('headquarter_id')<p role="alert">{{ $message }}</p>@enderror</div>
            <div class="admin-form-field"><label for="village-distance">Distance from HQ (km)</label><input id="village-distance" type="number" name="hq_distance_km" min="0" max="999999.99" step="0.01" value="{{ old('hq_distance_km', $village->hq_distance_km ?? '') }}" placeholder="e.g. 25">@error('hq_distance_km')<p role="alert">{{ $message }}</p>@enderror</div>
        </div>
    </section>
    <section class="village-form-section"><div class="village-section-heading"><span>03</span><div><h2>Map coordinates</h2><p>Find the location in Google Maps, then enter the latitude and longitude shown there.</p></div></div>
        <div class="village-map-actions"><a id="village-map-link" class="button secondary" href="https://www.google.com/maps" target="_blank" rel="noopener noreferrer">Find in Google Maps ↗</a><span>Search uses the selected area and location name. Check the pin before saving.</span></div>
        <div class="village-form-grid">
            <div class="admin-form-field"><label for="village-latitude">Latitude</label><input id="village-latitude" type="number" name="latitude" min="-90" max="90" step="any" value="{{ old('latitude', $village->latitude ?? '') }}" placeholder="e.g. 21.932234">@error('latitude')<p role="alert">{{ $message }}</p>@enderror</div>
            <div class="admin-form-field"><label for="village-longitude">Longitude</label><input id="village-longitude" type="number" name="longitude" min="-180" max="180" step="any" value="{{ old('longitude', $village->longitude ?? '') }}" placeholder="e.g. 86.751694">@error('longitude')<p role="alert">{{ $message }}</p>@enderror</div>
        </div>
    </section>
    <section class="village-form-section"><div class="village-section-heading"><span>04</span><div><h2>About this location</h2><p>Describe the community and visitor experience.</p></div></div>
        <div class="village-form-grid"><div class="admin-form-field village-form-full"><label for="village-community">Community</label><select id="village-community" name="community_id"><option value="">Select community</option>@foreach ($communities as $community)<option value="{{ $community->id }}" @selected((string) old('community_id', $village->community_id ?? '') === (string) $community->id)>{{ $community->name }}</option>@endforeach</select>@if (isset($village) && filled($village->community))<small>Imported source: {{ $village->community }}</small>@endif @error('community_id')<p role="alert">{{ $message }}</p>@enderror</div>
            <div class="admin-form-field village-form-full"><label for="village-short-description">Short description</label><textarea id="village-short-description" name="short_description" rows="2" maxlength="500">{{ old('short_description', $village->short_description ?? '') }}</textarea>@error('short_description')<p role="alert">{{ $message }}</p>@enderror</div>
            <div class="admin-form-field village-form-full"><label for="village-description">Description</label><textarea id="village-description" name="description" rows="5" maxlength="10000">{{ old('description', $village->description ?? '') }}</textarea>@error('description')<p role="alert">{{ $message }}</p>@enderror</div>
        </div>
    </section>
    <div class="actions village-form-actions"><button class="button" type="submit">{{ isset($village) ? 'Save changes' : 'Add village' }}</button><a class="button secondary" href="{{ route('admin.villages.index') }}">Cancel</a></div>
</form></div>
<script>
(() => {
    const state = document.getElementById('village-state');
    const district = document.getElementById('village-district');
    const taluka = document.getElementById('village-taluka');
    const name = document.getElementById('field-name');
    const mapLink = document.getElementById('village-map-link');
    const updateOptions = (select, allowed) => {
        Array.from(select.options).forEach(option => { if (option.value) option.hidden = !allowed(option); });
        if (select.selectedOptions[0]?.hidden) select.value = '';
        select.disabled = !Array.from(select.options).some(option => option.value && !option.hidden);
    };
    const updateMapLink = () => {
        const parts = [name?.value, taluka.selectedOptions[0]?.textContent, district.selectedOptions[0]?.textContent, state.selectedOptions[0]?.textContent, 'India'].filter(part => part && !part.startsWith('Select'));
        mapLink.href = 'https://www.google.com/maps/search/?api=1&query=' + encodeURIComponent(parts.join(', '));
    };
    const updateTalukas = () => { updateOptions(taluka, option => option.dataset.district === district.value && option.dataset.state === state.value); updateMapLink(); };
    state.addEventListener('change', () => { updateOptions(district, option => option.dataset.state === state.value); taluka.value = ''; updateTalukas(); });
    district.addEventListener('change', updateTalukas);
    taluka.addEventListener('change', updateMapLink);
    name?.addEventListener('input', updateMapLink);
    updateOptions(district, option => option.dataset.state === state.value);
    updateTalukas();
})();
</script>
@endsection
