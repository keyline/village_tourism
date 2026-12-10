<fieldset class="content-photos-fieldset" data-photo-editor>
    <legend>Photos (optional)</legend>
    <p class="muted">Add up to 10 JPEG, PNG, or WebP photos, or leave this empty. Maximum 40 MB and 40 megapixels per photo. Descriptions are optional.</p>
    @if (isset($record))
        @foreach ($record->photos as $photo)
            <div class="content-photo-existing" data-existing-photo>
                <img src="{{ route($photoRoute, [$record, $photo, 'thumbnail']) }}" alt="{{ $photo->description ?: 'Photo of '.$record->name }}" width="120" height="90">
                <label>Description <input type="text" name="existing_photo_descriptions[{{ $photo->id }}]" maxlength="200" value="{{ old('existing_photo_descriptions.'.$photo->id, $photo->description) }}"></label>
                <label class="content-photo-remove"><input type="checkbox" name="remove_photo_ids[]" value="{{ $photo->id }}" @checked(in_array($photo->id, old('remove_photo_ids', [])))> Remove photo</label>
                <small class="content-photo-removal-note" data-removal-note hidden>Selected for removal. Save changes to delete this photo.</small>
            </div>
        @endforeach
    @endif
    <div data-photo-rows></div>
    <button type="button" class="button secondary" data-add-photo>Add photo</button>
    @error('photos')<p role="alert">{{ $message }}</p>@enderror
</fieldset>
<script>
(() => {
    const editor = document.querySelector('[data-photo-editor]');
    const rows = editor.querySelector('[data-photo-rows]');
    editor.querySelectorAll('[data-existing-photo]').forEach(row => {
        const checkbox = row.querySelector('input[name="remove_photo_ids[]"]');
        const note = row.querySelector('[data-removal-note]');
        const updateRemoval = () => {
            row.classList.toggle('content-photo-existing--removing', checkbox.checked);
            note.hidden = !checkbox.checked;
        };
        checkbox.addEventListener('change', updateRemoval);
        updateRemoval();
    });
    let next = 0;
    editor.querySelector('[data-add-photo]').addEventListener('click', () => {
        const index = next++;
        const row = document.createElement('div'); row.className = 'content-photo-new';
        const fileLabel = document.createElement('label'); fileLabel.textContent = 'Photo';
        const file = document.createElement('input'); file.type = 'file'; file.name = `photos[${index}][file]`; file.accept = 'image/jpeg,image/png,image/webp'; fileLabel.append(file);
        const descriptionLabel = document.createElement('label'); descriptionLabel.textContent = 'Description (optional)';
        const description = document.createElement('input'); description.type = 'text'; description.name = `photos[${index}][description]`; description.maxLength = 200; descriptionLabel.append(description);
        description.addEventListener('input', () => { file.required = description.value.trim() !== ''; });
        const remove = document.createElement('button'); remove.type = 'button'; remove.className = 'button secondary'; remove.textContent = 'Remove'; remove.addEventListener('click', () => row.remove());
        row.append(fileLabel, descriptionLabel, remove); rows.append(row);
    });
    editor.closest('form').addEventListener('submit', () => {
        [...rows.children].forEach(row => {
            if (!row.querySelector('input[type=file]').files.length && !row.querySelector('input[type=text]').value.trim()) row.remove();
        });
        [...rows.children].forEach((row, index) => {
            row.querySelector('input[type=file]').name = `photos[${index}][file]`;
            row.querySelector('input[type=text]').name = `photos[${index}][description]`;
        });
    });
})();
</script>
<style>.admin-form-errors{padding:12px 14px;border:1px solid #b44848;border-radius:8px;background:#fff1f1;color:#852a2a}.content-photos-fieldset{min-width:0;margin:0;border:1px solid #bbcbbb;border-radius:8px;padding:16px;display:grid;gap:12px}.content-photos-fieldset>p{margin:0}.content-photos-fieldset>.button{justify-self:start}.content-photo-existing,.content-photo-new{display:flex;align-items:center;flex-wrap:wrap;gap:12px;padding:10px;border:1px solid #d8e3d8;border-radius:8px}.content-photo-existing img{object-fit:cover;border-radius:5px}.content-photo-existing label,.content-photo-new label{display:grid;gap:5px;flex:1;min-width:min(180px,100%)}.content-photo-existing .content-photo-remove{display:flex;align-items:center;justify-content:flex-start;gap:8px;flex:0 0 auto;min-width:0;cursor:pointer}.content-photo-remove input{width:18px;height:18px;accent-color:#9b3434}.content-photo-existing--removing{border-color:#ad5b5b;background:#fff5f5}.content-photo-removal-note{flex-basis:100%;color:#8a2c2c;font-weight:700}.content-photo-existing input[type=text],.content-photo-new input[type=text],.content-photo-new input[type=file]{width:100%;padding:9px;border:1px solid #bbcbbb;border-radius:6px}</style>
