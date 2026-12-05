<button type="button" class="content-photo-show" data-gallery-open="{{ $galleryId }}">Show Photos ({{ $record->photos->count() }})</button>
<dialog id="{{ $galleryId }}" class="content-photo-dialog" aria-label="Photos of {{ $record->name }}">
    <div class="content-photo-dialog-heading"><h2>{{ $record->name }} photos</h2><button type="button" data-gallery-close="{{ $galleryId }}" aria-label="Close photos">×</button></div>
    @forelse ($record->photos as $photo)
        <figure><a href="{{ route($photoRoute, [$record, $photo, 'original']) }}" target="_blank" rel="noopener noreferrer" aria-label="Open full resolution photo in a new tab"><img src="{{ route($photoRoute, [$record, $photo, 'thumbnail']) }}" alt="{{ $photo->description ?: 'Photo of '.$record->name }}" loading="lazy" width="180" height="135"></a><figcaption>{{ $photo->description ?: 'No description' }}</figcaption></figure>
    @empty
        <p>No photos yet.</p>
    @endforelse
</dialog>
