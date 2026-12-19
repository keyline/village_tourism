(() => {
    for (const photo of document.querySelectorAll('[data-preview-photo], [data-banner-preview-image]')) {
        const showCategory = () => { photo.hidden = true; };
        photo.addEventListener('error', showCategory);
        if (photo.complete && photo.naturalWidth === 0) showCategory();
    }
    const select = document.querySelector('[data-preview-state-select]');
    const preview = document.querySelector('[data-banner-state-preview]');
    if (!select || !preview) return;
    const update = () => {
        preview.dataset.region = select.value;
        preview.querySelector('[data-preview-state-label]').textContent = select.selectedOptions[0].textContent;
        preview.querySelector('[data-banner-state-caption]').textContent = select.selectedOptions[0].textContent;
    };
    select.addEventListener('change', update);
    update();
})();
