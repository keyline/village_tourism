<fieldset class="content-photos-fieldset" data-photo-editor>
    <legend>{{ $photosLabel ?? 'Photos (optional)' }}</legend>
    <p class="muted">Add up to 10 JPEG, PNG, or WebP photos, or leave this empty. Maximum upload size is 40 MB and 40 megapixels per photo. Stored photos are compressed to 200 KB or less. Descriptions are optional. You can select several photos at once.</p>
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
    <input type="file" data-photo-picker multiple accept="image/jpeg,image/png,image/webp" hidden>
    <button type="button" class="button secondary" data-add-photo>Add photos</button>
    <p class="muted" data-photo-status role="status" aria-live="polite"></p>
    <p data-photo-error role="alert" hidden></p>
    @error('photos')<p role="alert">{{ $message }}</p>@enderror
</fieldset>
<script src="{{ asset('content-photos.js') }}" defer></script>
<style>.admin-form-errors{padding:12px 14px;border:1px solid #b44848;border-radius:8px;background:#fff1f1;color:#852a2a}.content-photos-fieldset{min-width:0;margin:0;border:1px solid #bbcbbb;border-radius:8px;padding:16px;display:grid;gap:12px}.content-photos-fieldset>p{margin:0}.content-photos-fieldset>.button{justify-self:start}.content-photo-existing,.content-photo-new{display:flex;align-items:center;flex-wrap:wrap;gap:12px;padding:10px;border:1px solid #d8e3d8;border-radius:8px}.content-photo-existing img{object-fit:cover;border-radius:5px}.content-photo-existing label,.content-photo-new label{display:grid;gap:5px;flex:1;min-width:min(180px,100%)}.content-photo-existing .content-photo-remove{display:flex;align-items:center;justify-content:flex-start;gap:8px;flex:0 0 auto;min-width:0;cursor:pointer}.content-photo-remove input{width:18px;height:18px;accent-color:#9b3434}.content-photo-existing--removing{border-color:#ad5b5b;background:#fff5f5}.content-photo-removal-note{flex-basis:100%;color:#8a2c2c;font-weight:700}.content-photo-new img{width:80px;height:60px;object-fit:cover;border-radius:5px}.content-photo-filename{flex:1;min-width:0;overflow-wrap:anywhere}.content-photo-new label{flex:2}.content-photos-fieldset [hidden]{display:none}.content-photos-fieldset [data-photo-rows]{display:grid;gap:10px}.content-photos-fieldset [data-photo-error]{margin:0;color:#8a2c2c;font-weight:600}.content-photo-existing input[type=text],.content-photo-new input[type=text],.content-photo-new input[type=file]{width:100%;padding:9px;border:1px solid #bbcbbb;border-radius:6px}</style>
