const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { pathToFileURL } = require('node:url');
const { spawnSync } = require('node:child_process');

const chrome = 'C:/Program Files/Google/Chrome/Application/chrome.exe';

test('batch photo selection, removal, validation and multipart fields work in a real browser', { timeout: 30000 }, () => {
    const temporary = fs.mkdtempSync(path.join(os.tmpdir(), 'setu-photo-browser-'));
    const editors = [['multi', 0], ['limit', 8], ['invalid', 0], ['empty', 0], ['filename', 0], ['undo', 1]];
    const fixture = editors.map(([id, count]) => `<form id="${id}"><fieldset data-photo-editor>
        ${Array.from({ length: count }, (_, i) => `<div data-existing-photo>
            <input type="checkbox" name="remove_photo_ids[]" value="${i + 1}"><small data-removal-note hidden>Removal pending</small></div>`).join('')}
        <div data-photo-rows></div><input data-photo-picker type="file" multiple accept="image/jpeg,image/png,image/webp" hidden>
        <button type="button" data-add-photo>Add photos</button><p data-photo-status role="status"></p><p data-photo-error role="alert" hidden></p>
        </fieldset></form>`).join('');
    const scriptUrl = pathToFileURL(path.resolve(__dirname, '../public/content-photos.js')).href;
    const checks = String.raw`
        const results = [];
        const check = (name, action) => { try { action(); results.push({name, ok: true}); } catch (error) { results.push({name, ok: false, error: error.message}); } };
        const expect = (condition, message) => { if (!condition) throw Error(message); };
        const form = id => document.getElementById(id);
        const rows = id => [...form(id).querySelector('[data-photo-rows]').children];
        const png = Uint8Array.from(atob('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jRZkAAAAASUVORK5CYII='), ch => ch.charCodeAt(0));
        const photo = name => new File([png], name, {type: 'image/png'});
        const choose = (id, files) => {
            const transfer = new DataTransfer(); files.forEach(file => transfer.items.add(file));
            const picker = form(id).querySelector('[data-photo-picker]'); picker.files = transfer.files;
            picker.dispatchEvent(new Event('change', {bubbles: true}));
        };
        check('multiple selection creates a separate file and description per photo', () => {
            expect(form('multi').querySelector('[data-photo-picker]').multiple, 'Picker must allow multiple files');
            choose('multi', [photo('one.png'), photo('two.png'), photo('three.png')]);
            expect(rows('multi').length === 3, 'Three photo rows expected');
            expect(rows('multi').every(row => row.querySelector('input[type=file]').files.length === 1), 'Each row needs one real file');
            rows('multi')[1].querySelector('input[type=text]').value = 'Second photo description';
            const body = new FormData(form('multi'));
            expect(body.get('photos[1][file]').name === 'two.png', 'Second file missing from multipart body');
            expect(body.get('photos[1][description]') === 'Second photo description', 'Description not paired with its file');
        });
        check('removing a selected photo reindexes files while keeping descriptions', () => {
            rows('multi')[0].querySelector('button').click();
            choose('multi', [photo('four.png'), photo('five.png')]);
            const body = new FormData(form('multi'));
            expect(rows('multi').length === 4, 'Remaining files should survive adding another batch');
            expect(body.get('photos[0][file]').name === 'two.png', 'First surviving photo was lost');
            expect(body.get('photos[0][description]') === 'Second photo description', 'Description was lost during reindex');
            expect(body.get('photos[3][file]').name === 'five.png', 'New batch not appended');
        });
        check('retained existing photos count toward the limit and removal frees a place', () => {
            choose('limit', [photo('one.png'), photo('two.png'), photo('three.png')]);
            expect(rows('limit').length === 0, 'Overflow batch must not be partially accepted');
            expect(!form('limit').querySelector('[data-photo-error]').hidden, 'Overflow needs a visible error');
            const checkbox = form('limit').querySelector('input[type=checkbox]');
            checkbox.checked = true; checkbox.dispatchEvent(new Event('change'));
            choose('limit', [photo('one.png'), photo('two.png'), photo('three.png')]);
            expect(rows('limit').length === 3, 'Removing one existing photo should allow three new ones');
            expect(form('limit').querySelector('[data-add-photo]').disabled, 'Add button should disable at ten');
            expect(form('limit').querySelector('[data-photo-status]').textContent === '10 of 10 photos selected', 'Incorrect total');
        });
        check('bad formats and files larger than 40 MB reject the entire batch without losing prior selections', () => {
            choose('invalid', [photo('kept.png')]);
            choose('invalid', [photo('valid.png'), new File(['<svg/>'], 'bad.svg', {type: 'image/svg+xml'})]);
            expect(rows('invalid').length === 1, 'Invalid mixed batch should leave existing selection alone');
            choose('invalid', [new File([new Uint8Array(40 * 1024 * 1024 + 1)], 'large.png', {type: 'image/png'})]);
            expect(rows('invalid').length === 1, 'Oversize file should not be accepted');
            expect(!form('invalid').querySelector('[data-photo-error]').hidden, 'Validation error must be visible');
        });
        check('no photos is valid and cancelling the picker leaves the form empty', () => {
            choose('empty', []);
            expect(rows('empty').length === 0, 'Cancelling should not add an empty required file row');
            expect(new FormData(form('empty')).get('photos[0][file]') === null, 'Empty form must not upload a placeholder file');
            expect(form('empty').checkValidity(), 'Photos must be optional');
        });
        check('filenames render as text without injecting HTML', () => {
            choose('filename', [photo('<img onerror=alert(1)>.png')]);
            expect(rows('filename')[0].querySelector('.content-photo-filename').textContent === '<img onerror=alert(1)>.png', 'Filename changed');
            expect(rows('filename')[0].querySelectorAll('img').length === 1, 'Filename injected an image');
        });
        check('undoing an existing removal cannot submit more than ten photos', () => {
            const checkbox = form('undo').querySelector('input[type=checkbox]');
            checkbox.checked = true; checkbox.dispatchEvent(new Event('change'));
            choose('undo', Array.from({length: 10}, (_, i) => photo(i + '.png')));
            checkbox.checked = false; checkbox.dispatchEvent(new Event('change'));
            const event = new Event('submit', {bubbles: true, cancelable: true});
            form('undo').dispatchEvent(event);
            expect(event.defaultPrevented, 'An overflow form must not submit');
            expect(!form('undo').querySelector('[data-photo-error]').hidden, 'Overflow error missing');
            checkbox.checked = true; checkbox.dispatchEvent(new Event('change'));
            const valid = new Event('submit', {bubbles: true, cancelable: true});
            form('undo').dispatchEvent(valid);
            expect(!valid.defaultPrevented, 'Removing the extra photo should resolve the error');
        });
        document.getElementById('results').textContent = btoa(JSON.stringify(results));
    `;
    try {
        const html = path.join(temporary, 'photos.html');
        fs.writeFileSync(html, `<!doctype html><html><body>${fixture}<output id="results"></output><script src="${scriptUrl}"></script><script>${checks}</script></body></html>`);
        const browser = spawnSync(chrome, ['--headless', '--disable-gpu', '--no-first-run', '--no-default-browser-check',
            `--user-data-dir=${path.join(temporary, 'profile')}`, '--dump-dom', '--virtual-time-budget=1000', pathToFileURL(html).href],
            {encoding: 'utf8', timeout: 20000, windowsHide: true, maxBuffer: 1024 * 1024});
        assert.equal(browser.status, 0, browser.error?.message ?? browser.stderr);
        const encoded = browser.stdout.match(/<output id="results">([A-Za-z0-9+/=]+)<\/output>/);
        assert.ok(encoded, 'Browser did not complete the photo checks');
        const results = JSON.parse(Buffer.from(encoded[1], 'base64').toString());
        assert.equal(results.length, 7);
        assert.deepEqual(results.filter(result => !result.ok), []);
    } finally {
        const resolved = path.resolve(temporary);
        assert.ok(resolved.startsWith(path.resolve(os.tmpdir()) + path.sep));
        fs.rmSync(resolved, {recursive: true, force: true, maxRetries: 5, retryDelay: 100});
    }
});
