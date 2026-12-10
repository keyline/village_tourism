(() => {
    const videoId = value => {
        try {
            const url = new URL(value);
            if (url.protocol !== 'https:' || url.username || url.password || url.port) return null;
            let id;
            if (url.hostname === 'youtu.be') id = url.pathname.slice(1);
            else if (['youtube.com', 'www.youtube.com', 'm.youtube.com', 'www.youtube-nocookie.com'].includes(url.hostname)) {
                id = url.pathname === '/watch' ? url.searchParams.get('v') : url.pathname.match(/^\/(?:shorts|live|embed)\/([A-Za-z0-9_-]{11})\/?$/)?.[1];
            }
            return /^[A-Za-z0-9_-]{11}$/.test(id || '') ? id : null;
        } catch { return null; }
    };
    document.querySelectorAll('.content-video-preview img').forEach(image => {
        image.addEventListener('error', () => { image.hidden = true; });
    });
    document.querySelectorAll('[data-youtube-editor]').forEach(editor => {
        if (editor.dataset.ready) return;
        editor.dataset.ready = 'true';
        const rows = editor.querySelector('[data-video-rows]');
        const add = editor.querySelector('[data-add-video]');
        const bind = row => {
            const input = row.querySelector('[data-video-input]');
            const preview = row.querySelector('[data-video-preview]');
            const image = preview.querySelector('img');
            const error = row.querySelector('[data-video-error]');
            const update = (clearError = true) => {
                const id = videoId(input.value.trim());
                const message = input.value && !id ? 'Enter a valid HTTPS YouTube video link.' : '';
                input.setCustomValidity(message);
                if (clearError || message) error.textContent = message;
                preview.hidden = !id;
                preview.removeAttribute('href');
                if (id) {
                    preview.href = `https://www.youtube.com/watch?v=${id}`;
                    const source = `https://i.ytimg.com/vi/${id}/hqdefault.jpg`;
                    if (image.getAttribute('src') !== source) { image.hidden = false; image.src = source; }
                }
            };
            image.addEventListener('error', () => { image.hidden = true; });
            input.addEventListener('input', () => update());
            row.querySelector('[data-remove-video]').addEventListener('click', () => { row.remove(); add.disabled = rows.children.length >= 5; });
            update(false);
        };
        rows.querySelectorAll('[data-video-row]').forEach(bind);
        add.disabled = rows.children.length >= 5;
        add.addEventListener('click', () => {
            if (rows.children.length >= 5) return;
            const row = document.createElement('div'); row.className = 'content-video-row'; row.dataset.videoRow = '';
            const label = document.createElement('label'); label.textContent = 'Video link';
            const input = document.createElement('input'); input.type = 'url'; input.name = 'youtube_video_urls[]'; input.maxLength = 2048; input.dataset.videoInput = ''; input.placeholder = 'https://www.youtube.com/watch?v=...'; label.append(input);
            const preview = document.createElement('a'); preview.className = 'content-video-preview'; preview.dataset.videoPreview = ''; preview.target = '_blank'; preview.rel = 'noopener noreferrer'; preview.hidden = true;
            const image = document.createElement('img'); image.alt = 'YouTube video thumbnail'; image.loading = 'lazy'; image.referrerPolicy = 'no-referrer';
            const caption = document.createElement('span'); caption.textContent = 'Open on YouTube \u2197'; preview.append(image, caption);
            const remove = document.createElement('button'); remove.type = 'button'; remove.className = 'button secondary'; remove.dataset.removeVideo = ''; remove.textContent = 'Remove';
            const error = document.createElement('p'); error.setAttribute('role', 'alert'); error.dataset.videoError = '';
            row.append(label, preview, remove, error); rows.append(row); bind(row); input.focus(); add.disabled = rows.children.length >= 5;
        });
        editor.closest('form').addEventListener('submit', () => {
            rows.querySelectorAll('[data-video-input]').forEach(input => {
                input.value = input.value.trim();
                if (!input.value) input.closest('[data-video-row]').remove();
            });
        });
    });
})();
