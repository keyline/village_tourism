const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const path = require('node:path');
const template = fs.readFileSync(path.join(__dirname, '../resources/views/admin/villages/form.blade.php'), 'utf8');
const script = template.match(/<script>([\s\S]*?)<\/script>/)[1];

function setup(latitude = '21.9319838', longitude = '86.7465928', width = 600) {
    const elements = new Map();
    const element = id => {
        if (!elements.has(id)) {
            elements.set(id, {
                value: '', hidden: false, disabled: false, dataset: {}, style: {}, events: {},
                options: [{ value: '', hidden: false }], selectedOptions: [{ hidden: false }],
                addEventListener(name, callback) { this.events[name] = callback; },
                setAttribute() {}, scrollIntoView() {}, focus() {},
            });
        }
        return elements.get(id);
    };
    const pans = ['north', 'south', 'east', 'west'].map(direction => {
        const button = element('pan-' + direction);
        button.dataset.mapPan = direction;
        return button;
    });
    const zooms = ['in', 'out'].map(direction => {
        const button = element('zoom-' + direction);
        button.dataset.mapZoom = direction;
        return button;
    });
    element('village-state').value = '1';
    element('village-district').value = '2';
    element('village-latitude').value = latitude;
    element('village-longitude').value = longitude;
    const picker = element('village-map-picker');
    picker.hidden = true;
    picker.dataset.url = '/map';
    picker.querySelectorAll = selector => selector === '[data-map-pan]' ? pans : zooms;
    const image = element('village-map-image');
    image.complete = true;
    image.naturalWidth = 600;
    image.getBoundingClientRect = () => ({ left: 20, top: 30, width, height: width * 2 / 3 });
    vm.runInNewContext(script, {
        document: { getElementById: element }, URLSearchParams, AbortController,
        setTimeout: () => assert.fail('Opening an existing point should not schedule a lookup.'),
        clearTimeout() {}, fetch: () => assert.fail('No remote lookup is needed for an entered point.'),
    });
    return {
        element,
        open: () => element('village-map-open').events.click(),
        click: (x = width / 2, y = width / 3) => image.events.click({ clientX: 20 + x, clientY: 30 + y }),
        coordinates: () => [Number(element('village-latitude').value), Number(element('village-longitude').value)],
    };
}

for (const [latitude, longitude] of [[21.9319838, 86.7465928], [0, 0], [40.7, -74], [-33.9, 151.2]]) {
    test(`clicking the map center preserves ${latitude}, ${longitude}`, async () => {
        const map = setup(String(latitude), String(longitude));
        await map.open();

        map.click();

        const actual = map.coordinates();
        assert.ok(Math.abs(actual[0] - latitude) < 0.0000001, String(actual));
        assert.ok(Math.abs(actual[1] - longitude) < 0.0000001, String(actual));
    });
}

test('clicking east on a scaled map selects a nearby eastern longitude', async () => {
    const map = setup('21.9319838', '86.7465928', 300);
    await map.open();

    map.click(225, 100);

    assert.deepEqual(map.coordinates(), [21.9319838, 86.7530301]);
});

test('panning east keeps the map in the same area and selecting its center matches the image', async () => {
    const map = setup();
    await map.open();

    map.element('pan-east').events.click();
    map.click();

    assert.deepEqual(map.coordinates(), [21.9319838, 86.7530301]);
    const imageLongitude = Number(new URLSearchParams(map.element('village-map-image').src.split('?')[1]).get('longitude'));
    assert.ok(Math.abs(imageLongitude - 86.7530301) < 0.0000001);
});

test('zooming out preserves the center coordinate', async () => {
    const map = setup();
    await map.open();

    map.element('zoom-out').events.click();
    map.click();

    assert.deepEqual(map.coordinates(), [21.9319838, 86.7465928]);
});

test('panning across the date line wraps longitude into its valid range', async () => {
    const map = setup('0', '179.999');
    await map.open();

    map.element('pan-east').events.click();
    map.click();

    assert.deepEqual(map.coordinates(), [0, -179.9945627]);
});
