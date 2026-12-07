import {
    BlockQuote,
    Bold,
    ClassicEditor,
    Essentials,
    Heading,
    Italic,
    Link,
    List,
    Paragraph,
} from 'ckeditor5';
import 'ckeditor5/ckeditor5.css';
import '../css/local-business-editor.css';

const description = document.getElementById('local-business-description');

if (description) {
    ClassicEditor.create(description, {
        licenseKey: 'GPL',
        plugins: [Essentials, Paragraph, Heading, Bold, Italic, Link, List, BlockQuote],
        toolbar: ['undo', 'redo', '|', 'heading', '|', 'bold', 'italic', 'link', '|', 'bulletedList', 'numberedList', 'blockQuote'],
        link: {
            defaultProtocol: 'https://',
            addTargetToExternalLinks: true,
        },
    }).then((editor) => {
        description.form?.addEventListener('submit', () => {
            description.value = editor.getData();
        });
    }).catch((error) => {
        console.error('The description editor could not start.', error);
    });
}
