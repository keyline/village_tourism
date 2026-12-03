@props(['admin', 'active' => 'dashboard'])

<aside class="sidebar" aria-label="Main navigation">
    <a class="brand" href="{{ route('home') }}">
        <span class="brand-mark"><svg class="icon" aria-hidden="true"><use href="#i-home"/></svg></span>
        <span><span class="brand-name">village tourism</span><span class="brand-sub">Super Admin</span></span>
    </a>
    <p class="nav-label">Workspace</p>
    <nav class="nav-list" aria-label="Admin sections">
        <x-admin.navigation :active="$active" />
    </nav>
    <div class="sidebar-bottom"><div class="admin-chip"><span class="avatar">SA</span><span><strong>{{ $admin->name }}</strong><small>Super Admin account</small></span></div></div>
</aside>
