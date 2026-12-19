@props(['state' => 'Jharkhand', 'title' => null])
<div class="app-preview-header">
    @if ($title)
        <div class="app-preview-detail-title"><span aria-hidden="true">&larr;</span><span title="{{ $title }}">{{ $title }}</span></div>
    @else
    <div class="app-preview-brand"><img src="{{ asset('images/admin/setu-icon.svg') }}" width="38" height="38" alt=""><div><strong>SETU</strong> <small data-preview-state-label>{{ $state }}</small><p>Discover local experiences</p></div></div>
    @endif
    <img class="app-preview-state-art app-preview-state-art--jharkhand" src="{{ asset('images/admin/xd-jharkhand-header.webp') }}" width="94" height="64" alt="Jharkhand artwork">
    <img class="app-preview-state-art app-preview-state-art--odisha" src="{{ asset('images/admin/xd-odisha-header.svg') }}" width="94" height="64" alt="Odisha artwork">
</div>
