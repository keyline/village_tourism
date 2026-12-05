<fieldset class="content-photos-fieldset" data-photo-editor>
    <legend>Photos</legend>
    <p class="muted">Add up to 10 JPEG, PNG, or WebP photos. Maximum 40 MB and 40 megapixels per photo. Descriptions are optional.</p>
    @if (isset($record))
        @foreach ($record->photos as $photo)
            <div class="content-photo-existing">
                <img src="{{ route($photoRoute, [$record, $photo, 'thumbnail']) }}" alt="{{ $photo->description ?: 'Photo of '.$record->name }}" width="120" height="90">
                <label>Description <input type="text" name="existing_photo_descriptions[{{ $photo->id }}]" maxlength="200" value="{{ old('existing_photo_descriptions.'.$photo->id, $photo->description) }}"></label>
                <label><input type="checkbox" name="remove_photo_ids[]" value="{{ $photo->id }}" @checked(in_array($photo->id, old('remove_photo_ids', [])))> Remove photo</label>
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
    let next = 0;
    editor.querySelector('[data-add-photo]').addEventListener('click', () => {
        const index = next++;
        const row = document.createElement('div'); row.className = 'content-photo-new';
        const fileLabel = document.createElement('label'); fileLabel.textContent = 'Photo';
        const file = document.createElement('input'); file.type = 'file'; file.name = `photos[${index}][file]`; file.accept = 'image/jpeg,image/png,image/webp'; file.required = true; fileLabel.append(file);
        const descriptionLabel = document.createElement('label'); descriptionLabel.textContent = 'Description (optional)';
        const description = document.createElement('input'); description.type = 'text'; description.name = `photos[${index}][description]`; description.maxLength = 200; descriptionLabel.append(description);
        const remove = document.createElement('button'); remove.type = 'button'; remove.className = 'button secondary'; remove.textContent = 'Remove'; remove.addEventListener('click', () => row.remove());
        row.append(fileLabel, descriptionLabel, remove); rows.append(row);
    });
    editor.closest('form').addEventListener('submit', () => {
        [...rows.children].forEach((row, index) => {
            row.querySelector('input[type=file]').name = `photos[${index}][file]`;
            row.querySelector('input[type=text]').name = `photos[${index}][description]`;
        });
    });
})();
</script>
<style>.content-photos-fieldset{border:1px solid #bbcbbb;border-radius:8px;padding:16px;display:grid;gap:12px}.content-photo-existing,.content-photo-new{display:flex;align-items:center;flex-wrap:wrap;gap:12px;padding:10px;border:1px solid #d8e3d8;border-radius:8px}.content-photo-existing img{object-fit:cover;border-radius:5px}.content-photo-existing label,.content-photo-new label{display:grid;gap:5px;flex:1;min-width:180px}.content-photo-existing input[type=text],.content-photo-new input[type=text]{width:100%;padding:9px;border:1px solid #bbcbbb;border-radius:6px}</style>
