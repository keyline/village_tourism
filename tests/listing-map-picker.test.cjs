const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const path = require('node:path');
const script = fs.readFileSync(path.join(__dirname, '../public/admin-listing-location.js'), 'utf8');
const flush = async () => { for (let i = 0; i < 12; i++) await Promise.resolve(); };
const deferred = () => { let resolve, reject; const promise = new Promise((yes, no) => { resolve = yes; reject = no; }); return {promise, resolve, reject}; };

class Element {
    value = '';
    hidden = false;
    disabled = false;
    textContent = '';
    children = [];
    events = new Map();
    attributes = {};
    addEventListener(name, callback) { this.events.set(name, [...(this.events.get(name) || []), callback]); }
    emit(name, event = {}) { return Promise.all((this.events.get(name) || []).map(callback => callback(event))); }
    setAttribute(name, value) { this.attributes[name] = value; }
    replaceChildren(...children) { this.children = children; }
}

function setup({latitude = '21.9319838', longitude = '86.7465928', places, key = 'test-client-key'} = {}) {
    const elements = new Map();
    const element = selector => {
        if (!elements.has(selector)) elements.set(selector, new Element());
        return elements.get(selector);
    };
    const root = element('root');
    root.dataset = {mapsKey: key, centerUrl: '/admin/map-center'};
    root.querySelector = element;
    root.querySelectorAll = () => [element('[data-close-map]')];
    const form = new Element();
    form.querySelector = selector => selector.includes('village_ids') || selector.includes('taluka_id') ? null : element(selector);
    root.closest = () => form;
    element('[name="latitude"]').value = latitude;
    element('[name="longitude"]').value = longitude;
    element('[name="state_id"]').value = '1';
    element('[name="district_id"]').value = '2';
    element('[data-map-search-label]').id = 'place-search-label';
    const picker = element('[data-map-picker]');
    picker.showModal = () => { picker.open = true; };
    picker.close = (value = '') => { picker.open = false; picker.returnValue = value; picker.emit('close'); };
    const maps = [], controls = [], requests = [], timers = new Map();
    let timerId = 0;
    class FakeMap extends Element {
        constructor(canvas, options) { super(); this.point = {...options.center}; this.zoom = options.zoom; this.bounds = {north: 22, south: 21, east: 87, west: 86}; maps.push(this); }
        addListener(name, callback) { this.addEventListener(name, callback); }
        getCenter() { return {toJSON: () => ({...this.point})}; }
        getZoom() { return this.zoom; }
        getBounds() { return this.bounds; }
        setCenter(point) { this.point = {...point}; this.emit('center_changed'); }
        panTo(point) { this.setCenter(point.toJSON()); }
        setZoom(zoom) { if (zoom !== this.zoom) { this.zoom = zoom; this.emit('zoom_changed'); } }
    }
    class PlaceAutocompleteElement extends Element {
        constructor(options) { super(); this.locationBias = options.locationBias; controls.push(this); }
    }
    const google = {maps: {
        Map: FakeMap, RenderingType: {RASTER: 'RASTER'}, event: {clearInstanceListeners: map => map.events.clear()},
        importLibrary: name => { assert.equal(name, 'places'); return places ? places({PlaceAutocompleteElement}) : Promise.resolve({PlaceAutocompleteElement}); }
    }};
    const window = new Element();
    window.google = google;
    vm.runInNewContext(script, {
        window, google, document: {querySelectorAll: () => [root]}, URLSearchParams, AbortController,
        setTimeout: callback => { const id = ++timerId; timers.set(id, callback); return id; },
        clearTimeout: id => timers.delete(id),
        fetch: async () => ({ok: true, status: 200, json: async () => ({latitude: 21.9, longitude: 86.7, zoom: 14})})
    });
    return {
        element, picker, maps, controls, timers, form,
        get map() { return maps.at(-1); },
        get search() { return controls.at(-1); },
        get confirm() { return element('[data-confirm-location]'); },
        coordinates: () => [element('[name="latitude"]').value, element('[name="longitude"]').value],
        open: async () => { await element('[data-open-map]').emit('click'); await flush(); if (maps.length) await maps.at(-1).emit('idle'); await flush(); },
        select(point, wait = Promise.resolve(), control = controls.at(-1)) {
            return control.emit('gmp-select', {placePrediction: {toPlace: () => ({location: point && {toJSON: () => point}, fetchFields: async options => { requests.push(Array.from(options.fields)); await wait; }})}});
        },
        requests
    };
}

test('a place search updates the pin, but only confirmation writes the coordinates', async () => {
    const ui = setup();
    await ui.open();
    assert.equal(ui.search.attributes['aria-labelledby'], 'place-search-label');
    await ui.select({lat: 21.934, lng: 86.747});
    assert.deepEqual(ui.map.point, {lat: 21.934, lng: 86.747});
    assert.equal(ui.map.zoom, 17);
    assert.deepEqual(ui.requests, [['location']]);
    assert.deepEqual(ui.coordinates(), ['21.9319838', '86.7465928']);
    assert.equal(ui.confirm.disabled, true);
    await ui.map.emit('idle');
    await ui.confirm.emit('click');
    assert.deepEqual(ui.coordinates(), ['21.9340000', '86.7470000']);
    assert.equal(ui.picker.open, false);
    assert.match(ui.element('[data-map-status]').textContent, /Save the listing/);
});

test('cancel discards a searched point and reopening restores the previous coordinates', async () => {
    const ui = setup();
    await ui.open();
    await ui.select({lat: 22, lng: 87});
    await ui.map.emit('idle');
    await ui.element('[data-close-map]').emit('click');
    assert.deepEqual(ui.coordinates(), ['21.9319838', '86.7465928']);
    await ui.open();
    assert.deepEqual(ui.map.point, {lat: 21.9319838, lng: 86.7465928});
    assert.equal(ui.controls.length, 2);
});

test('manual pin adjustment after a search is the point that gets confirmed', async () => {
    const ui = setup();
    await ui.open();
    await ui.select({lat: 22, lng: 87});
    await ui.map.emit('idle');
    await ui.map.emit('click', {latLng: {toJSON: () => ({lat: 22.0001, lng: 87.0002})}});
    await ui.map.emit('idle');
    await ui.confirm.emit('click');
    assert.deepEqual(ui.coordinates(), ['22.0001000', '87.0002000']);
});

test('a newer selected place wins when detail requests resolve out of order', async () => {
    const ui = setup(), first = deferred();
    await ui.open();
    const stale = ui.select({lat: 22, lng: 87}, first.promise);
    await ui.select({lat: 23, lng: 88});
    await ui.map.emit('idle');
    first.resolve();
    await stale;
    assert.deepEqual(ui.map.point, {lat: 23, lng: 88});
    await ui.confirm.emit('click');
    assert.deepEqual(ui.coordinates(), ['23.0000000', '88.0000000']);
});

test('manual movement cancels a pending search so late details cannot move the pin', async () => {
    const ui = setup(), pending = deferred();
    await ui.open();
    const result = ui.select({lat: 22, lng: 87}, pending.promise);
    await ui.map.emit('idle');
    assert.equal(ui.confirm.disabled, true);
    await ui.map.emit('dragstart');
    ui.map.setCenter({lat: 24, lng: 89});
    await ui.map.emit('idle');
    pending.resolve();
    await result;
    await ui.confirm.emit('click');
    assert.deepEqual(ui.coordinates(), ['24.0000000', '89.0000000']);
});

test('closing and reopening ignores a previous dialog search response', async () => {
    const ui = setup(), pending = deferred();
    await ui.open();
    const oldControl = ui.search;
    const result = ui.select({lat: 22, lng: 87}, pending.promise);
    ui.picker.close();
    await ui.open();
    pending.resolve();
    await result;
    await ui.select({lat: 25, lng: 90}, Promise.resolve(), oldControl);
    assert.deepEqual(ui.map.point, {lat: 21.9319838, lng: 86.7465928});
    assert.deepEqual(ui.coordinates(), ['21.9319838', '86.7465928']);
});

test('changing district clears the old point and invalidates a pending search', async () => {
    const ui = setup(), pending = deferred();
    await ui.open();
    const result = ui.select({lat: 22, lng: 87}, pending.promise);
    ui.element('[name="district_id"]').value = '3';
    await ui.element('[name="district_id"]').emit('change');
    pending.resolve();
    await result;
    assert.equal(ui.picker.open, false);
    assert.deepEqual(ui.coordinates(), ['', '']);
});

for (const point of [null, {lat: 91, lng: 87}, {lat: 22, lng: NaN}]) {
    test(`an invalid place (${JSON.stringify(point)}) cannot confirm stale coordinates`, async () => {
        const ui = setup();
        await ui.open();
        await ui.select(point);
        await ui.map.emit('idle');
        await ui.confirm.emit('click');
        assert.equal(ui.confirm.disabled, true);
        assert.equal(ui.picker.open, true);
        assert.deepEqual(ui.coordinates(), ['21.9319838', '86.7465928']);
        assert.match(ui.element('[data-map-search-status]').textContent, /could not be located/);
    });
}

test('a failed detail lookup keeps the form unchanged and manual selection still works', async () => {
    const ui = setup();
    await ui.open();
    const pending = deferred();
    const result = ui.select({lat: 22, lng: 87}, pending.promise);
    pending.reject(new Error('Provider response with private configuration'));
    await result;
    assert.doesNotMatch(ui.element('[data-map-search-status]').textContent, /private configuration/);
    assert.equal(ui.confirm.disabled, true);
    await ui.map.emit('dragstart');
    ui.map.setCenter({lat: 23, lng: 88});
    await ui.map.emit('idle');
    await ui.confirm.emit('click');
    assert.deepEqual(ui.coordinates(), ['23.0000000', '88.0000000']);
});

test('a denied autocomplete request cannot apply its pending place details', async () => {
    const ui = setup(), pending = deferred();
    await ui.open();
    const result = ui.select({lat: 22, lng: 87}, pending.promise);
    await ui.search.emit('gmp-error');
    pending.resolve();
    await result;
    assert.deepEqual(ui.map.point, {lat: 21.9319838, lng: 86.7465928});
    assert.equal(ui.confirm.disabled, true);
    assert.match(ui.element('[data-map-search-status]').textContent, /Place search is unavailable/);
});

test('a Places library failure keeps the map and manual confirmation available', async () => {
    const ui = setup({places: () => Promise.reject(new Error('Places not enabled'))});
    await ui.open();
    assert.equal(ui.confirm.disabled, false);
    assert.match(ui.element('[data-map-search-status]').textContent, /still choose a point/);
    await ui.map.emit('click', {latLng: {toJSON: () => ({lat: 22, lng: 87})}});
    await ui.map.emit('idle');
    await ui.confirm.emit('click');
    assert.deepEqual(ui.coordinates(), ['22.0000000', '87.0000000']);
});

test('a stalled Places library times out without blocking map confirmation', async () => {
    const ui = setup({places: () => new Promise(() => {})});
    await ui.open();
    for (const callback of ui.timers.values()) callback();
    await flush();
    assert.match(ui.element('[data-map-search-status]').textContent, /still choose a point/);
    assert.equal(ui.confirm.disabled, false);
});

test('a library finishing after cancellation cannot add a search to the closed dialog', async () => {
    const library = deferred();
    let implementation;
    const ui = setup({places: value => { implementation = value; return library.promise; }});
    await ui.open();
    ui.picker.close();
    library.resolve(implementation);
    await flush();
    assert.equal(ui.controls.length, 0);
    assert.equal(ui.element('[data-map-search-control]').children.length, 0);
    await ui.open();
    assert.equal(ui.controls.length, 1);
    assert.equal(ui.element('[data-map-search-control]').children.length, 1);
});

test('search suggestions are biased to the visible map and follow manual panning', async () => {
    const ui = setup();
    await ui.open();
    assert.equal(ui.search.locationBias, ui.map.bounds);
    ui.map.bounds = {north: 24, south: 23, east: 89, west: 88};
    await ui.map.emit('idle');
    assert.equal(ui.search.locationBias, ui.map.bounds);
    let prevented = false;
    await ui.search.emit('keydown', {key: 'Enter', preventDefault: () => { prevented = true; }});
    assert.equal(prevented, true);
    assert.equal(ui.picker.open, true);
});

test('selecting the same place again and selecting zero coordinates remain valid', async () => {
    const ui = setup({latitude: '0', longitude: '0'});
    await ui.open();
    await ui.select({lat: 0, lng: 0});
    await ui.map.emit('idle');
    await ui.select({lat: 0, lng: 0});
    assert.equal(ui.confirm.disabled, false);
    await ui.confirm.emit('click');
    assert.deepEqual(ui.coordinates(), ['0.0000000', '0.0000000']);
});

test('the Google search cannot submit the listing while its dialog is open', async () => {
    const ui = setup();
    await ui.open();
    let prevented = false;
    await ui.form.emit('submit', {preventDefault: () => { prevented = true; }});
    assert.equal(prevented, true);
    ui.picker.close();
    prevented = false;
    await ui.form.emit('submit', {preventDefault: () => { prevented = true; }});
    assert.equal(prevented, false);
});

test('an area centre alone is not an exact location until a place or pin is chosen', async () => {
    const ui = setup({latitude: '', longitude: ''});
    await ui.open();
    assert.equal(ui.confirm.disabled, true);
    await ui.select({lat: 22, lng: 87});
    await ui.map.emit('idle');
    await ui.confirm.emit('click');
    assert.deepEqual(ui.coordinates(), ['22.0000000', '87.0000000']);
});
