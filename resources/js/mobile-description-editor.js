import { ClassicEditor, descriptionEditorConfig } from './description-editor-config.js';

let editor;
let loading = false;
const send = (message) => window.EditorBridge?.postMessage(JSON.stringify(message));
const plainText = () => {
    const document = new DOMParser().parseFromString(
        editor.getData().replace(/<(?:br\b[^>]*|\/(?:p|h2|h3|li|ul|ol|blockquote)\s*)>/giu, '\n'),
        'text/html',
    );
    return document.body.textContent.trim();
};
const state = (type) => send({ type, html: editor.getData(), plainText: plainText() });

window.setDescription = (html, textScale = 1) => {
    loading = true;
    editor.setData(html);
    document.documentElement.style.setProperty('--editor-font-size', `${16 * textScale}px`);
    loading = false;
    state('loaded');
};
window.finishDescription = () => state('commit');

ClassicEditor.create(document.getElementById('description'), descriptionEditorConfig).then((instance) => {
    editor = instance;
    editor.model.document.on('change:data', () => {
        if (!loading) state('changed');
    });
    send({ type: 'ready' });
}).catch(() => send({ type: 'error' }));
