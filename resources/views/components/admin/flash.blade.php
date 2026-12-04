@props(['success' => session('status'), 'error' => session('error')])
@if ($success || $error)
<div {{ $attributes }}>
@if ($success)<p class="admin-notice admin-notice-success" role="status">{{ $success }}</p>@endif
@if ($error)<p class="admin-notice admin-notice-error" role="alert">{{ $error }}</p>@endif
</div>
@endif
