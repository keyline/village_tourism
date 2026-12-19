(() => {
    const countWords = (value, richText) => {
        if (richText && value.includes('<')) {
            const document = new DOMParser().parseFromString(
                value.replace(/<(?:br\b[^>]*|\/(?:p|h2|h3|li|ul|ol|blockquote)\s*)>/giu, ' '),
                'text/html',
            );
            document.querySelectorAll('script,style,iframe,object,embed,svg,math,form,template').forEach((node) => node.remove());
            value = document.body.textContent;
        }
        return (value.match(/[^\s\u0085]+/gu) || []).length;
    };

    document.querySelectorAll('textarea[data-max-words], textarea[data-max-characters]').forEach((field) => {
        const limit = field.hasAttribute('data-max-words') ? Number(field.dataset.maxWords) : null;
        const characterLimit = Number(field.dataset.maxCharacters ?? field.maxLength);
        const richText = field.dataset.richText === 'true';
        const counter = document.getElementById(`${field.id}-count`);
        const update = () => {
            const count = limit === null ? 0 : countWords(field.value, richText);
            const characters = Array.from(richText ? field.value : field.value.trim()).length;
            const message = limit !== null && count > limit
                ? `${field.dataset.wordLabel} must not exceed ${limit} words.`
                : characters > characterLimit
                ? `${field.dataset.wordLabel} must not exceed ${characterLimit.toLocaleString('en-US')} characters${richText ? ', including formatting' : ', including spaces'}.`
                : '';
            const summary = limit === null
                ? `${characters} / ${characterLimit} characters (including spaces).`
                : `${count} / ${limit} words (maximum ${characterLimit.toLocaleString('en-US')} characters).`;
            counter.textContent = summary + (message ? ` ${message}` : '');
            field.setAttribute('aria-invalid', String(Boolean(message)));
            if (!richText) field.setCustomValidity(message);
            return !message;
        };
        field.addEventListener('input', update);
        field.form?.addEventListener('reset', () => setTimeout(update, 0));
        field.form?.addEventListener('submit', (event) => {
            if (update()) return;
            event.preventDefault();
            if (richText) {
                (field.parentElement.querySelector('.ck-editor__editable') || field).focus();
            } else {
                field.reportValidity();
            }
        });
        update();
    });
})();
