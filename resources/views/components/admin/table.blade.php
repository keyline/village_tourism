@props(['headers' => [], 'emptyMessage' => 'No records found.', 'wide' => false])
@php($wide = $wide || count($headers) > 3)
<div {{ $attributes->class(['admin-table-wrap']) }} tabindex="0" role="region" aria-label="Records table">
<table class="admin-table{{ $wide ? ' admin-table--wide' : '' }}"><thead><tr>@foreach ($headers as $header)<th scope="col">{{ $header }}</th>@endforeach</tr></thead>
<tbody>@if (trim((string) $slot) !== ''){{ $slot }}@else<tr><td colspan="{{ max(1, count($headers)) }}" class="admin-table-empty">{{ $emptyMessage }}</td></tr>@endif</tbody></table>
</div>
@if ($wide)<p class="admin-table-hint">Swipe or scroll horizontally to view all columns.</p>@endif
