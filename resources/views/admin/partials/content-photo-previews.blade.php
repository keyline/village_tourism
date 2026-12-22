<section class="content-photo-section" aria-label="Listing photos">
    <h2>Photos ({{ $record->photos->count() }})</h2>
    <div class="content-photo-previews">
        @forelse ($record->photos as $photo)
            <figure>
                <a href="{{ route($photoRoute, [$record, $photo, 'original']) }}" data-photo-viewer-open data-photo-alt="{{ $photo->description ?: 'Photo of '.$record->name }}" data-photo-caption="{{ $photo->description }}" aria-label="View full-size photo">
                    <img src="{{ route($photoRoute, [$record, $photo, 'thumbnail']) }}" alt="{{ $photo->description ?: 'Photo of '.$record->name }}" loading="lazy" width="120" height="90">
                </a>
                @if ($photo->description)<figcaption>{{ $photo->description }}</figcaption>@endif
            </figure>
        @empty
            <div class="admin-photo-empty">
                @php($photoModule = array_search($record::class, \App\Services\ContentModules::MODELS, true))
                @if ($photoModule)<img src="{{ asset('images/admin/xd-jharkhand-'.$photoModule.'.svg') }}" width="48" height="48" alt="{{ \App\Services\ContentModules::LABELS[$photoModule] }} category artwork">@endif
                <p class="muted">No photos added.</p>
            </div>
        @endforelse
    </div>
</section>
@include('admin.partials.content-photo-viewer')
