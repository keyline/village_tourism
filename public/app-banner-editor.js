(() => {
    const form = document.querySelector('[data-banner-editor]');
    if (!form) return;
    for (const field of form.querySelectorAll('[data-banner-field]')) {
        const preview = document.querySelector(`[data-banner-preview="${field.dataset.bannerField}"]`);
        const update = () => { preview.textContent = field.value; };
        field.addEventListener('input', update);
        update();
    }
    let previewUrl;
    form.querySelector('[data-banner-image]').addEventListener('change', (event) => {
        const image = document.querySelector('[data-banner-preview-image]');
        const file = event.target.files[0];
        if (!file) return;
        if (previewUrl) URL.revokeObjectURL(previewUrl);
        previewUrl = URL.createObjectURL(file);
        image.src = previewUrl;
        image.hidden = false;
    });
})();
