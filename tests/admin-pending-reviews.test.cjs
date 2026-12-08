const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const path = require('node:path');
const script = fs.readFileSync(path.join(__dirname, '../public/admin-pending-reviews.js'), 'utf8');

function setup(hasMenu = true) {
    const documentEvents = {};
    const menuEvents = {};
    let focused = false;
    const menu = {
        open: true,
        contains: (target) => target === 'inside',
        querySelector: () => ({ focus: () => { focused = true; } }),
        addEventListener: (name, callback) => { menuEvents[name] = callback; },
    };
    const forbidden = () => assert.fail('Pending counts must not request background updates.');
    vm.runInNewContext(script, {
        document: {
            querySelector: () => hasMenu ? menu : null,
            addEventListener: (name, callback) => { documentEvents[name] = callback; },
        },
        fetch: forbidden, setInterval: forbidden, setTimeout: forbidden,
    });
    return { menu, documentEvents, menuEvents, isFocused: () => focused };
}

test('pending menu opens without polling or visibility refresh handlers', () => {
    const { documentEvents, menuEvents } = setup();
    assert.equal(documentEvents.visibilitychange, undefined);
    assert.equal(menuEvents.toggle, undefined);
});
test('clicking outside closes the menu while clicking inside preserves it', () => {
    const { menu, documentEvents } = setup();
    documentEvents.click({ target: 'inside' });
    assert.equal(menu.open, true);
    documentEvents.click({ target: 'outside' });
    assert.equal(menu.open, false);
});
test('Escape closes the menu and restores keyboard focus', () => {
    const { menu, menuEvents, isFocused } = setup();
    menuEvents.keydown({ key: 'Escape' });
    assert.equal(menu.open, false);
    assert.equal(isFocused(), true);
});
test('pages without a pending menu need no handlers or requests', () => {
    assert.deepEqual(Object.keys(setup(false).documentEvents), []);
});
