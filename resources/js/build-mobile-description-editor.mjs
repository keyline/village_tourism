import { build } from 'vite';
import { mkdir, copyFile } from 'node:fs/promises';
import { resolve, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '../..');
const outDir = resolve(root, 'village_tourism_app/assets/description_editor');
await build({
    configFile: false,
    publicDir: false,
    build: {
        outDir,
        emptyOutDir: false,
        lib: {
            entry: resolve(root, 'resources/js/mobile-description-editor.js'),
            name: 'SetuDescriptionEditor',
            formats: ['iife'],
            fileName: () => 'editor.js',
            cssFileName: 'editor',
        },
        minify: true,
    },
});
await mkdir(outDir, { recursive: true });
await copyFile(resolve(root, 'resources/js/mobile-description-editor.html'), resolve(outDir, 'index.html'));
