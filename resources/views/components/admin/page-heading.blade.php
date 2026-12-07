@props(['backUrl' => null, 'backLabel' => 'Back to dashboard'])
<div {{ $attributes->merge(['class' => 'admin-heading']) }}>
    <div class="admin-heading-main">
        <a class="button secondary admin-back" href="{{ $backUrl ?? route('admin.dashboard') }}" aria-label="{{ $backLabel }}" title="{{ $backLabel }}"><svg class="icon" aria-hidden="true" viewBox="0 0 24 24"><path d="M19 12H5m6 6-6-6 6-6"/></svg></a>
        <div>{{ $slot }}</div>
    </div>
    @isset($actions){{ $actions }}@endisset
</div>
