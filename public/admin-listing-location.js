(() => {
    let mapsLoading;
    function loadMaps(key) {
        if (!key) return Promise.reject(new Error('The map is not configured. Enter coordinates manually or contact your administrator.'));
        if (window.google?.maps?.Map) return Promise.resolve();
        if (mapsLoading) return mapsLoading;
        mapsLoading = new Promise((resolve, reject) => {
            const script = document.createElement('script');
            const timer = setTimeout(() => fail(), 20000);
            const fail = () => {
                clearTimeout(timer);
                script.remove();
                mapsLoading = undefined;
                reject(new Error('The map could not be loaded. Check your connection and Maps API configuration.'));
            };
            window.setuAdminMapsReady = () => { clearTimeout(timer); resolve(); };
            window.gm_authFailure = () => {
                fail();
                window.dispatchEvent(new Event('setu-maps-error'));
            };
            script.onerror = fail;
            script.async = true;
            script.src = 'https://maps.googleapis.com/maps/api/js?' + new URLSearchParams({key, v: 'quarterly', loading: 'async', callback: 'setuAdminMapsReady'});
            document.head.append(script);
        });
        return mapsLoading;
    }

    document.querySelectorAll('[data-listing-location]').forEach(root => {
        const form = root.closest('form');
        const lat = root.querySelector('[name="latitude"]');
        const lng = root.querySelector('[name="longitude"]');
        const status = root.querySelector('[data-map-status]');
        const picker = root.querySelector('[data-map-picker]');
        const canvas = root.querySelector('[data-map-canvas]');
        const pin = root.querySelector('[data-map-pin]');
        const confirm = root.querySelector('[data-confirm-location]');
        const link = root.querySelector('[data-open-location]');
        const caption = root.querySelector('[data-map-caption]');
        const message = root.querySelector('[data-map-message]');
        const retry = root.querySelector('[data-retry-map]');
        let map, center, selection, chosen = false, ready = false, generation = 0, pending;
        const validPoint = point => point && Number.isFinite(point.lat) && Number.isFinite(point.lng) && Math.abs(point.lat) <= 90 && Math.abs(point.lng) <= 180;
        const valid = () => lat.value !== '' && lng.value !== '' && validPoint({lat: Number(lat.value), lng: Number(lng.value)});
        const updateLink = () => {
            link.hidden = !valid();
            if (valid()) link.href = 'https://www.google.com/maps/search/?api=1&query=' + encodeURIComponent(lat.value + ',' + lng.value);
        };
        function clearMap() {
            generation++;
            pending?.abort();
            if (map) google.maps.event.clearInstanceListeners(map);
            map = undefined;
            canvas.replaceChildren();
            ready = false;
            pin.hidden = true;
            confirm.disabled = true;
        }
        function showMessage(title, text, canRetry = false) {
            message.hidden = false;
            root.querySelector('[data-map-message-title]').textContent = title;
            root.querySelector('[data-map-message-text]').textContent = text;
            retry.hidden = !canRetry;
        }
        function fail(text) {
            clearMap();
            picker.setAttribute('aria-busy', 'false');
            ready = false;
            confirm.disabled = true;
            pin.hidden = true;
            showMessage('Map unavailable', text, true);
            caption.textContent = 'Close the map to enter coordinates manually. Your form is unchanged.';
        }
        async function findCenter(signal) {
            const state = form.querySelector('[name="state_id"]'), district = form.querySelector('[name="district_id"]');
            if (!state.value || !district.value) throw new Error('Select a state and district in the form first.');
            const params = new URLSearchParams({state_id: state.value, district_id: district.value});
            const village = form.querySelector('[name="village_ids[]"]:checked');
            if (village) params.set('village_id', village.value);
            const taluka = form.querySelector('[name="taluka_id"]');
            if (taluka?.value) params.set('taluka_id', taluka.value);
            const response = await fetch(root.dataset.centerUrl + '?' + params, {credentials: 'same-origin', headers: {Accept: 'application/json'}, signal});
            if (response.redirected || response.status === 401 || response.status === 419) throw new Error('Your session has expired. Sign in again in another tab, then retry. Your form has been kept.');
            const errors = {
                403: 'This map request is not permitted. Check your sign-in.',
                404: 'No map center was found. Enter coordinates in the form.',
                422: 'Check the selected state, district and village.',
                429: 'Too many requests. Wait a minute and try again.',
                503: 'The map service is not configured. Enter coordinates in the form.'
            };
            if (!response.ok) throw new Error(errors[response.status] || 'The selected area could not be loaded. Try again.');
            const data = await response.json();
            if (data.latitude === null || data.longitude === null || data.latitude === '' || data.longitude === '') throw new Error('This area has no valid map center.');
            const point = {lat: Number(data.latitude), lng: Number(data.longitude)};
            if (!validPoint(point)) throw new Error('This area has no valid map center.');
            return {point, zoom: Math.max(5, Math.min(20, Number(data.zoom) || 15)), notice: typeof data.message === 'string' ? data.message : ''};
        }
        async function openMap() {
            clearMap();
            const request = generation;
            pending = new AbortController();
            picker.setAttribute('aria-busy', 'true');
            showMessage('Loading map', 'Opening the selected area...');
            selection = valid() ? {lat: Number(lat.value), lng: Number(lng.value)} : null;
            chosen = !!selection;
            caption.textContent = 'Your coordinates will change only after you confirm.';
            try {
                await loadMaps(root.dataset.mapsKey);
                if (request !== generation || !picker.open) return;
                const area = selection ? {point: selection, zoom: 16, notice: ''} : await findCenter(pending.signal);
                if (request !== generation || !picker.open) return;
                center = area.point;
                map = new google.maps.Map(canvas, {
                    center, zoom: area.zoom, minZoom: 5, maxZoom: 20,
                    disableDefaultUI: true, zoomControl: true, keyboardShortcuts: true,
                    gestureHandling: 'greedy', clickableIcons: false,
                    tilt: 0, heading: 0, mapTypeId: 'roadmap', renderingType: google.maps.RenderingType.RASTER
                });
                const currentMap = map;
                const current = () => request === generation && picker.open && map === currentMap;
                map.addListener('center_changed', () => {
                    if (!current()) return;
                    confirm.disabled = true;
                    if (map.getCenter()?.toJSON().lat !== center.lat || map.getCenter()?.toJSON().lng !== center.lng) chosen = true;
                });
                map.addListener('dragstart', () => { if (current()) { chosen = true; confirm.disabled = true; } });
                map.addListener('zoom_changed', () => { if (current()) confirm.disabled = true; });
                map.addListener('click', event => {
                    if (!current() || !ready || !event.latLng) return;
                    chosen = true;
                    confirm.disabled = true;
                    map.panTo(event.latLng);
                });
                map.addListener('idle', () => {
                    if (!current()) return;
                    ready = true;
                    message.hidden = true;
                    pin.hidden = false;
                    const point = map.getCenter()?.toJSON();
                    selection = chosen && validPoint(point) ? point : null;
                    confirm.disabled = !selection;
                    caption.textContent = selection ? 'Check the pin, then confirm this location.' : (area.notice || 'Move the map or click the exact place to choose a location.');
                    picker.setAttribute('aria-busy', 'false');
                });
            } catch (error) {
                if (request === generation && error.name !== 'AbortError') fail(error.message || 'The map is unavailable. Try again.');
            } finally {
                if (request === generation) picker.setAttribute('aria-busy', 'false');
            }
        }
        window.addEventListener('setu-maps-error', () => {
            if (picker.open) fail('Google Maps could not authorize this key. Check that Maps JavaScript API, billing and key restrictions are configured.');
        });
        retry.addEventListener('click', openMap);
        root.querySelector('[data-open-map]').addEventListener('click', () => {
            picker.returnValue = '';
            picker.showModal();
            openMap();
        });
        picker.addEventListener('close', () => {
            if (picker.open) return;
            clearMap();
            status.textContent = picker.returnValue === 'confirmed' ? 'Location selected. Save the listing to keep this location.'
                : picker.returnValue === 'area' ? 'Area changed. Choose the exact location again.'
                : valid() ? 'Your previous coordinates are unchanged.' : 'Choose a location or enter its coordinates.';
        });
        root.querySelectorAll('[data-close-map]').forEach(button => button.addEventListener('click', () => picker.close()));
        picker.addEventListener('click', event => {
            if (event.target !== picker) return;
            const box = picker.getBoundingClientRect();
            if (event.clientX < box.left || event.clientX > box.right || event.clientY < box.top || event.clientY > box.bottom) picker.close();
        });
        confirm.addEventListener('click', () => {
            if (!selection || !ready || confirm.disabled) return;
            lat.value = selection.lat.toFixed(7);
            lng.value = selection.lng.toFixed(7);
            updateLink();
            picker.close('confirmed');
        });
        [lat, lng].forEach(input => input.addEventListener('input', () => {
            if (picker.open) picker.close();
            else clearMap();
            updateLink();
        }));
        let areaScope = form.querySelector('[name="state_id"]').value + ':' + form.querySelector('[name="district_id"]').value;
        ['state_id', 'district_id'].forEach(name => form.querySelector('[name="' + name + '"]').addEventListener('change', () => {
            const next = form.querySelector('[name="state_id"]').value + ':' + form.querySelector('[name="district_id"]').value;
            if (next === areaScope) return;
            areaScope = next;
            if (picker.open) picker.close('area');
            clearMap();
            lat.value = '';
            lng.value = '';
            updateLink();
            status.textContent = 'Area changed. Choose the exact location again.';
        }));
        updateLink();
    });
})();
