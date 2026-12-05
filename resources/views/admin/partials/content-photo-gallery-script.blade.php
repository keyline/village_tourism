<script>
document.addEventListener('click', event => {
    const open = event.target.closest('[data-gallery-open]');
    if (open) document.getElementById(open.dataset.galleryOpen).showModal();
    const close = event.target.closest('[data-gallery-close]');
    if (close) document.getElementById(close.dataset.galleryClose).close();
});
</script>
<style>.content-photo-show{border:0;background:none;color:#285b3c;text-decoration:underline;cursor:pointer;font:inherit}.content-photo-dialog{border:0;border-radius:12px;max-width:min(850px,92vw);max-height:85vh;padding:22px;box-shadow:0 15px 50px #0005}.content-photo-dialog::backdrop{background:#0008}.content-photo-dialog-heading{display:flex;justify-content:space-between;align-items:center;gap:24px}.content-photo-dialog-heading h2{margin:0 0 16px}.content-photo-dialog-heading button{border:0;background:none;font-size:2rem;cursor:pointer}.content-photo-dialog figure{display:inline-grid;vertical-align:top;gap:6px;width:190px;margin:8px}.content-photo-dialog img{object-fit:cover;border-radius:8px}.content-photo-dialog figcaption{overflow-wrap:anywhere;font-size:.9rem}</style>
