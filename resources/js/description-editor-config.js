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

export const descriptionEditorConfig = {
    licenseKey: 'GPL',
    plugins: [Essentials, Paragraph, Heading, Bold, Italic, Link, List, BlockQuote],
    toolbar: ['undo', 'redo', '|', 'heading', '|', 'bold', 'italic', 'link', '|', 'bulletedList', 'numberedList', 'blockQuote'],
    link: { defaultProtocol: 'https://', addTargetToExternalLinks: true },
};

export { ClassicEditor };
