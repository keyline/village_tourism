@once
<dialog class="content-photo-viewer" data-photo-viewer aria-labelledby="content-photo-viewer-title">
    <div class="content-photo-viewer-heading">
        <h2 id="content-photo-viewer-title">Photo preview</h2>
        <form method="dialog"><button type="submit" aria-label="Close photo preview">&times;</button></form>
    </div>
    <figure>
        <img data-photo-viewer-image alt="">
        <figcaption data-photo-viewer-caption hidden></figcaption>
    </figure>
</dialog>
<script>
document.addEventListener('click', event => {
    const trigger = event.target.closest('[data-photo-viewer-open]');
    const dialog = document.querySelector('[data-photo-viewer]');

    if (trigger && dialog && typeof dialog.showModal === 'function') {
        event.preventDefault();
        const image = dialog.querySelector('[data-photo-viewer-image]');
        const caption = dialog.querySelector('[data-photo-viewer-caption]');
        image.src = trigger.href;
        image.alt = trigger.dataset.photoAlt || '';
        caption.textContent = trigger.dataset.photoCaption || '';
        caption.hidden = caption.textContent === '';
        if (!dialog.open) dialog.showModal();
        return;
    }

    if (event.target === dialog) dialog.close();
});

document.querySelector('[data-photo-viewer]')?.addEventListener('close', event => {
    const image = event.currentTarget.querySelector('[data-photo-viewer-image]');
    image.removeAttribute('src');
    image.alt = '';
});
</script>
<style>
.content-photo-viewer{width:min(960px,calc(100vw - 32px));max-height:90vh;margin:auto;padding:16px;border:0;border-radius:12px;background:#101010;color:#fff;box-shadow:0 18px 60px #0009}.content-photo-viewer::backdrop{background:#000b}.content-photo-viewer-heading{display:flex;align-items:center;justify-content:space-between;gap:24px;margin-bottom:12px}.content-photo-viewer-heading h2{margin:0;color:inherit;font-size:1.1rem}.content-photo-viewer-heading form{margin:0}.content-photo-viewer-heading button{display:grid;width:36px;height:36px;padding:0;border:1px solid #ffffff55;border-radius:50%;background:#ffffff12;color:#fff;cursor:pointer;font-size:1.75rem;line-height:1;place-items:center}.content-photo-viewer figure{display:grid;gap:10px;margin:0}.content-photo-viewer img{display:block;width:auto;max-width:100%;height:auto;max-height:calc(90vh - 94px);margin:auto;border-radius:8px;object-fit:contain}.content-photo-viewer figcaption{text-align:center;overflow-wrap:anywhere}
</style>
@endonce
