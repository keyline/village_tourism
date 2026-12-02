@props(['success' => session('status'), 'error' => session('error')])
<div {{ $attributes }}>
@if ($success)<p class="admin-notice admin-notice-success" role="status">{{ $success }}</p>@endif
@if ($error)<p class="admin-notice admin-notice-error" role="alert">{{ $error }}</p>@endif
</div>
@once<style>.admin-notice{padding:12px 16px;border-radius:9px;margin:0 0 16px}.admin-notice-success{background:#e7f4e8;color:#245338;border:1px solid #b9dfbe}.admin-notice-error{background:#fcebe9;color:#963d34;border:1px solid #efc4bd}</style>@endonce
