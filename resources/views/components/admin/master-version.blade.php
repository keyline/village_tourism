@props(['record'])
<input type="hidden" name="version" value="{{ $record->version }}">
@error('version')<p class="error" role="alert">{{ $message }}</p>@enderror
@if (session('master_conflict_key') === $record->getTable().':'.$record->getKey())
    <div class="admin-notice admin-notice-error" role="alert">
        <p>Latest saved name: <strong>{{ $record->name }}</strong></p>
        <p>The form below contains your unsaved entries. <a href="{{ url()->current() }}" target="_blank" rel="noopener">View the latest saved values in a new tab</a> and compare before saving again.</p>
    </div>
@endif
