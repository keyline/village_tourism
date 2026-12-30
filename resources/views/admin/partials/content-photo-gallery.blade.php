<button type="button" class="content-photo-show" data-gallery-open="{{ $galleryId }}">Show Photos ({{ $record->photos->count() }})</button>
<dialog id="{{ $galleryId }}" class="content-photo-dialog" aria-label="Photos of {{ $record->name }}">
    <div class="content-photo-dialog-heading"><h2>{{ $record->name }} photos</h2><button type="button" data-gallery-close="{{ $galleryId }}" aria-label="Close photos">×</button></div>
    @forelse ($record->photos as $photo)
        <figure><a href="{{ route($photoRoute, [$record, $photo, 'original']) }}" data-photo-viewer-open data-photo-alt="{{ $photo->description ?: 'Photo of '.$record->name }}" data-photo-caption="{{ $photo->description }}" aria-label="View full-size photo"><img src="{{ route($photoRoute, [$record, $photo, 'thumbnail']) }}" alt="{{ $photo->description ?: 'Photo of '.$record->name }}" loading="lazy" width="180" height="135"></a><figcaption>{{ $photo->description ?: 'No description' }}</figcaption></figure>
    @empty
        <div class="admin-photo-empty">
                @php($photoModule = array_search($record::class, \App\Services\ContentModules::MODELS, true))
                @if ($photoModule)<img src="{{ asset('images/admin/xd-jharkhand-'.$photoModule.'.svg') }}" width="48" height="48" alt="{{ \App\Services\ContentModules::LABELS[$photoModule] }} category artwork">@endif
                <p>No photos yet.</p>
            </div>
    @endforelse
</dialog>
@include('admin.partials.content-photo-viewer')
