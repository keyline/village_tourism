(() => {
    const form = document.querySelector('[data-banner-editor]');
    if (!form) return;
    for (const field of form.querySelectorAll('[data-banner-field]')) {
        const preview = document.querySelector(`[data-banner-preview="${field.dataset.bannerField}"]`);
        const defaults = { title: 'Your banner headline', button: 'Discover villages' };
        const update = () => {
            preview.textContent = field.value || defaults[field.dataset.bannerField] || '';
            preview.hidden = !preview.textContent;
        };
        field.addEventListener('input', update);
        update();
    }
    const targetState = form.querySelector('[data-banner-state-target]');
    const previewState = document.querySelector('[data-preview-state-select]');
    if (targetState && previewState) {
        const updateState = () => {
            const region = targetState.selectedOptions[0]?.dataset.previewRegion;
            previewState.disabled = Boolean(region);
            if (region) previewState.value = region;
            previewState.dispatchEvent(new Event('change', { bubbles: true }));
        };
        targetState.addEventListener('change', updateState);
        updateState();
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
