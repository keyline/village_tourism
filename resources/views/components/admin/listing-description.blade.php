@props(['value' => null])
<div class="local-business-description">{!! app(\App\Services\ListingDescription::class)->sanitize($value ?? '') !!}</div>
