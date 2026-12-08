<section class="content-photo-section" aria-label="Listing photos">
    <h2>Photos ({{ $record->photos->count() }})</h2>
    <div class="content-photo-previews">
        @forelse ($record->photos as $photo)
            <figure>
                <a href="{{ route($photoRoute, [$record, $photo, 'original']) }}" target="_blank" rel="noopener noreferrer" aria-label="Open full resolution photo in a new tab">
                    <img src="{{ route($photoRoute, [$record, $photo, 'thumbnail']) }}" alt="{{ $photo->description ?: 'Photo of '.$record->name }}" loading="lazy" width="120" height="90">
                </a>
                @if ($photo->description)<figcaption>{{ $photo->description }}</figcaption>@endif
            </figure>
        @empty
            <p class="muted">No photos added.</p>
        @endforelse
    </div>
</section>
