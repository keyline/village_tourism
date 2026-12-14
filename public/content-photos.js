(() => {
    document.querySelectorAll('[data-photo-editor]').forEach(editor => {
        const rows = editor.querySelector('[data-photo-rows]');
        const picker = editor.querySelector('[data-photo-picker]');
        const add = editor.querySelector('[data-add-photo]');
        const status = editor.querySelector('[data-photo-status]');
        const error = editor.querySelector('[data-photo-error]');
        const existing = [...editor.querySelectorAll('[data-existing-photo]')];
        const count = () => existing.filter(row => !row.querySelector('input[name="remove_photo_ids[]"]').checked).length + rows.children.length;
        const showError = message => {
            error.textContent = message;
            error.hidden = !message;
        };
        const sync = () => {
            const total = count();
            add.disabled = total >= 10;
            status.textContent = `${total} of 10 photos selected`;
            showError(total > 10 ? 'Keep at most 10 photos. Remove a photo or select an existing photo for removal.' : '');
            [...rows.children].forEach((row, index) => {
                row.querySelector('input[type=file]').name = `photos[${index}][file]`;
                row.querySelector('input[type=text]').name = `photos[${index}][description]`;
            });
        };
        existing.forEach(row => {
            const checkbox = row.querySelector('input[name="remove_photo_ids[]"]');
            const note = row.querySelector('[data-removal-note]');
            const update = () => {
                row.classList.toggle('content-photo-existing--removing', checkbox.checked);
                note.hidden = !checkbox.checked;
                sync();
            };
            checkbox.addEventListener('change', update);
            update();
        });
        add.addEventListener('click', () => picker.click());
        picker.addEventListener('change', () => {
            const files = [...picker.files];
            picker.value = '';
            if (!files.length) return;
            if (count() + files.length > 10) {
                showError(`You can add ${Math.max(0, 10 - count())} more photos. Select a smaller batch.`);
                return;
            }
            const invalid = files.find(file => !/\.(jpe?g|png|webp)$/i.test(file.name) ||
                (file.type && !['image/jpeg', 'image/png', 'image/webp'].includes(file.type)) || file.size > 40 * 1024 * 1024);
            if (invalid) {
                showError(`${invalid.name}: choose a JPEG, PNG or WebP photo up to 40 MB.`);
                return;
            }
            files.forEach(selected => {
                const row = document.createElement('div');
                row.className = 'content-photo-new';
                const file = document.createElement('input');
                file.type = 'file';
                file.hidden = true;
                const transfer = new DataTransfer();
                transfer.items.add(selected);
                file.files = transfer.files;
                const image = document.createElement('img');
                const url = URL.createObjectURL(selected);
                image.src = url;
                image.alt = 'Selected photo';
                image.width = 80;
                image.height = 60;
                image.addEventListener('error', () => { image.hidden = true; });
                const filename = document.createElement('span');
                filename.className = 'content-photo-filename';
                filename.textContent = selected.name;
                const label = document.createElement('label');
                label.textContent = 'Description (optional)';
                const description = document.createElement('input');
                description.type = 'text';
                description.maxLength = 200;
                label.append(description);
                const remove = document.createElement('button');
                remove.type = 'button';
                remove.className = 'button secondary';
                remove.textContent = 'Remove';
                remove.addEventListener('click', () => {
                    URL.revokeObjectURL(url);
                    row.remove();
                    sync();
                });
                row.append(file, image, filename, label, remove);
                rows.append(row);
            });
            sync();
        });
        editor.closest('form').addEventListener('submit', event => {
            sync();
            if (count() > 10) event.preventDefault();
        });
        sync();
    });
})();
