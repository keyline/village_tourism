@props(['record', 'tour' => false])
<div class="registration-details-full"><dt>{{ $tour ? 'Meeting / starting point' : 'Listing location' }}</dt><dd>
@if ($record->latitude !== null && $record->longitude !== null)
    {{ $record->latitude }}, {{ $record->longitude }} ? <a href="https://www.google.com/maps/search/?api=1&amp;query={{ rawurlencode($record->latitude.','.$record->longitude) }}" target="_blank" rel="noopener noreferrer">View on map</a>
@else
    Exact listing location not set. The app uses the existing village location.
@endif
</dd></div>
