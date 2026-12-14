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

    document.querySelectorAll('textarea[data-max-words]').forEach((field) => {
        const limit = Number(field.dataset.maxWords);
        const richText = field.dataset.richText === 'true';
        const counter = document.getElementById(`${field.id}-count`);
        const update = () => {
            const count = countWords(field.value, richText);
            const message = count > limit
                ? `${field.dataset.wordLabel} must not exceed ${limit} words.`
                : field.value.length > field.maxLength
                ? `${field.dataset.wordLabel} must not exceed ${field.maxLength.toLocaleString('en-US')} characters, including formatting.`
                : '';
            counter.textContent = `${count} / ${limit} words (maximum ${Number(field.maxLength).toLocaleString('en-US')} characters).${message ? ` ${message}` : ''}`;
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
