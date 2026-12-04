@props(['admin', 'active' => 'dashboard'])

<aside class="sidebar" aria-label="Main navigation">
    <x-brand />
    <p class="nav-label">Workspace</p>
    <nav class="nav-list" aria-label="Admin sections">
        <x-admin.navigation :active="$active" />
    </nav>
    <div class="sidebar-bottom"><div class="admin-chip"><span class="avatar">SA</span><span><strong>{{ $admin->name }}</strong><small>Super Admin account</small></span></div></div>
</aside>
