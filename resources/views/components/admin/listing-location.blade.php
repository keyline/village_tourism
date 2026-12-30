@props(['record' => null, 'tour' => false])
@php
    $required = !$record || $record->latitude !== null || $record->longitude !== null;
    $dialogId = 'listing-location-'.Str::random(10);
@endphp
<section class="admin-form-full listing-location" data-listing-location data-maps-key="{{ config('services.google_maps.client_key') }}" data-center-url="{{ route('admin.villages.map-center') }}">
    <div class="listing-location-heading">
        <div><h2>{{ $tour ? 'Meeting / starting point' : 'Listing location' }}</h2><p class="muted">{{ $tour ? 'Choose where visitors should meet to start this tour.' : 'Choose the exact place visitors should come to.' }}</p></div>
        <button type="button" class="button secondary" data-open-map aria-haspopup="dialog" aria-controls="{{ $dialogId }}"><svg class="icon" aria-hidden="true"><use href="#i-map"/></svg>Choose on map</button>
    </div>
    <div class="admin-form-grid">
        <div class="admin-form-field"><label for="listing-latitude">Latitude{{ $required ? ' *' : '' }}</label><input id="listing-latitude" name="latitude" type="number" step="any" min="-90" max="90" value="{{ old('latitude', $record?->latitude) }}" @required($required) placeholder="e.g. 21.932234">@error('latitude')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-field"><label for="listing-longitude">Longitude{{ $required ? ' *' : '' }}</label><input id="listing-longitude" name="longitude" type="number" step="any" min="-180" max="180" value="{{ old('longitude', $record?->longitude) }}" @required($required) placeholder="e.g. 86.751694">@error('longitude')<p role="alert">{{ $message }}</p>@enderror</div>
    </div>
    <div class="listing-location-status"><p class="muted" role="status" aria-live="polite" data-map-status>{{ $record && !$required ? 'Exact location has not been added to this existing listing.' : 'Enter coordinates or choose and confirm a point on the map.' }}</p><a data-open-location target="_blank" rel="noopener noreferrer" hidden>View selected location</a></div>
    <dialog id="{{ $dialogId }}" class="listing-map-dialog" data-map-picker aria-labelledby="{{ $dialogId }}-title" aria-describedby="{{ $dialogId }}-help">
        <header class="listing-map-heading"><div><h2 id="{{ $dialogId }}-title">{{ $tour ? 'Choose the meeting point' : 'Choose listing location' }}</h2><p id="{{ $dialogId }}-help">Search for a place or move the map to place the pin. Scroll or pinch to zoom.</p></div><button type="button" class="listing-map-icon-button" data-close-map aria-label="Close map"><svg class="icon" aria-hidden="true" viewBox="0 0 24 24"><path d="m6 6 12 12M18 6 6 18"/></svg></button></header>
        <div class="listing-map-search" role="group" aria-labelledby="{{ $dialogId }}-search-label">
            <p id="{{ $dialogId }}-search-label" data-map-search-label>Search for a place</p>
            <div data-map-search-control></div>
            <input type="search" placeholder="Search places, villages or landmarks" aria-label="Search for a place" data-map-search-placeholder disabled>
            <p class="muted" data-map-search-status role="status" aria-live="polite">Loading place search...</p>
        </div>
        <div class="listing-map-stage">
            <div class="listing-map-viewport" data-map-viewport>
                <div class="listing-map-canvas" data-map-canvas aria-label="Interactive map: move to choose the listing location"></div>
                <span class="listing-map-pin" data-map-pin aria-hidden="true" hidden><svg width="30" height="38" viewBox="0 0 24 32" fill="currentColor"><path d="M12 0a12 12 0 0 0-12 12c0 9 12 20 12 20s12-11 12-20A12 12 0 0 0 12 0Z"/><circle cx="12" cy="12" r="4" fill="white"/></svg></span>
                <div class="listing-map-message" data-map-message role="status" aria-live="polite"><svg class="icon" aria-hidden="true"><use href="#i-map"/></svg><strong data-map-message-title>Loading map</strong><p data-map-message-text>Finding the selected area...</p><button type="button" class="button secondary" data-retry-map hidden>Try again</button></div>
            </div>
        </div>
        <footer class="listing-map-footer"><p data-map-caption role="status" aria-live="polite">Choose a point to continue.</p><div class="actions"><button type="button" class="button secondary" data-close-map>Cancel</button><button type="button" class="button" data-confirm-location disabled>Confirm this location</button></div></footer>
    </dialog>
</section>
@once
<script src="{{ asset('admin-listing-location.js') }}?v={{ filemtime(public_path('admin-listing-location.js')) }}" defer></script>
@endonce
