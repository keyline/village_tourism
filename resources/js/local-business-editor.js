import { ClassicEditor, descriptionEditorConfig } from './description-editor-config.js';

document.querySelectorAll('textarea[data-rich-text="true"]').forEach((description) => {
    ClassicEditor.create(description, descriptionEditorConfig).then((editor) => {
        const syncDescription = () => {
            description.value = editor.getData();
            description.dispatchEvent(new Event('input', { bubbles: true }));
        };
        editor.model.document.on('change:data', syncDescription);
        syncDescription();
        description.form?.addEventListener('submit', syncDescription);
    }).catch((error) => {
        console.error('The description editor could not start.', error);
    });
});
