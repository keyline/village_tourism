<!doctype html>
<html lang="en">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Dashboard | {{ config('app.name') }}</title>
    <x-brand-head />
    @include('admin.partials.styles')
</head>
<body>
    @include('admin.partials.icons')
    <div class="shell">
        <x-admin.sidebar :admin="$admin" active="dashboard" />
        <div class="workspace">
            <header class="topbar">
                <div class="topbar-inner">
                <x-admin.mobile-navigation active="dashboard" />
                <div class="mobile-brand"><x-brand compact /></div>
                <div class="breadcrumb"><span>Workspace</span><span aria-hidden="true">/</span><strong>Dashboard</strong></div>
                <div class="top-actions">
                    <span class="secure-pill"><svg class="icon" aria-hidden="true"><use href="#i-shield"/></svg>Secure session</span>
                    <x-admin.confirm-dialog :action="route('admin.logout')" title="Log out?" message="You will need to sign in again to access the dashboard." confirm-label="Log out">
                        <x-slot:trigger><button class="logout" type="button" aria-label="Log out"><svg class="icon" aria-hidden="true"><use href="#i-logout"/></svg><span>Log out</span></button></x-slot:trigger>
                    </x-admin.confirm-dialog>
                </div>
                </div>
            </header>
            <main class="content">
                <x-admin.flash />
                <div class="page-heading"><div><p class="eyebrow">Super Admin overview</p><h1>Welcome back, {{ $admin->name }}</h1><p>Manage the communities, heritage and local enterprises connected through SETU.</p></div><span class="date-chip">{{ config('app.name') }} workspace</span></div>
                <section class="hero" aria-labelledby="hero-title">
                    <div class="hero-copy"><span class="hero-kicker">Your workspace is ready</span><h2 id="hero-title">Every village story starts here.</h2><p>Your secure dashboard brings approvals, listings and community activity into one place as each module is introduced.</p><a class="hero-link" href="#modules">Explore modules <svg class="icon" aria-hidden="true"><use href="#i-arrow"/></svg></a></div>
                    <svg class="hero-art" viewBox="0 0 320 185" role="img" aria-label="Illustrated village houses and hills"><path fill="#a7be8f" d="M0 128q64-32 126 4t194-14v67H0Z"/><path fill="#799c77" d="M0 147q80-29 162 8t158-12v42H0Z"/><circle cx="257" cy="32" r="23" fill="#e7cf87"/><path d="M28 185V99l42-34 42 34v86" fill="#e2bc84"/><path d="m16 100 54-48 54 48" fill="#a96040"/><path d="M59 185v-52h23v52" fill="#755140"/><path d="M171 185v-65l40-31 41 31v65" fill="#efcc99"/><path d="m159 121 52-44 53 44" fill="#9d5d42"/><path d="M202 185v-39h20v39" fill="#78563f"/><path d="M280 185V93" stroke="#315c3c" stroke-width="9"/><circle cx="279" cy="78" r="30" fill="#4d7950"/><circle cx="299" cy="94" r="22" fill="#588358"/><path d="M0 181q89-20 164 4h156" fill="none" stroke="#d6c59a" stroke-width="8"/></svg>
                </section>
                <div class="section-title"><h2>At a glance</h2><p>Live villager registration totals.</p></div>
                <section class="metrics" aria-label="Dashboard totals">
                    <article class="metric"><div class="metric-top"><span class="metric-icon"><svg class="icon" aria-hidden="true"><use href="#i-users"/></svg></span></div><p class="metric-value">{{ $pendingVillagerCount }}</p><h3 class="metric-label">Pending villager approvals</h3><p class="metric-note"><a href="{{ route('admin.villagers.pending', ['status' => 'pending']) }}">Review pending applications</a></p></article>
                    <article class="metric"><div class="metric-top"><span class="metric-icon"><svg class="icon" aria-hidden="true"><use href="#i-list"/></svg></span></div><p class="metric-value">&mdash;</p><h3 class="metric-label">Pending listing approvals</h3><p class="metric-note">Awaiting listings module</p></article>
                    <article class="metric"><div class="metric-top"><span class="metric-icon"><svg class="icon" aria-hidden="true"><use href="#i-map"/></svg></span></div><p class="metric-value">{{ $registeredVillagerCount }}</p><h3 class="metric-label">Registered villagers</h3><p class="metric-note"><a href="{{ route('admin.villagers.pending') }}">View all registrations</a></p></article>
                    <article class="metric"><div class="metric-top"><span class="metric-icon"><svg class="icon" aria-hidden="true"><use href="#i-chart"/></svg></span></div><p class="metric-value">&mdash;</p><h3 class="metric-label">Registered tourists</h3><p class="metric-note">Awaiting tourist records</p></article>
                </section>
                <div class="panels">
                    <section class="panel" aria-labelledby="attention-title">
                        <div class="panel-header"><div><h2 id="attention-title">Needs attention</h2><p>Villager applications waiting for your decision.</p></div><span class="panel-badge">{{ $pendingVillagerCount }} pending</span></div>
                        <div class="empty-state">
                            <span class="empty-state-icon"><svg class="icon" aria-hidden="true"><use href="#i-users"/></svg></span>
                            <h3>{{ $pendingVillagerCount > 0 ? 'Villager applications need review' : 'No applications awaiting review' }}</h3>
                            <p>{{ $pendingVillagerCount > 0 ? 'Review each profile before approving access to the workspace.' : 'Approved and rejected applications remain available in Villagers.' }}</p>
                            <a href="{{ route('admin.villagers.pending', ['status' => $pendingVillagerCount > 0 ? 'pending' : 'all']) }}">{{ $pendingVillagerCount > 0 ? 'Review applications' : 'View all registrations' }}</a>
                        </div>
                    </section>
                    <section class="panel" aria-labelledby="readiness-title"><div class="panel-header"><div><h2 id="readiness-title">Workspace readiness</h2><p>Modules are being introduced in stages.</p></div></div><div class="readiness"><div class="readiness-row"><span class="status-dot ready"></span><span>Secure admin access</span><small class="ready-text">Ready</small></div><div class="readiness-row"><span class="status-dot ready"></span><span>Village directory</span><small class="ready-text">Ready</small></div><div class="readiness-row"><span class="status-dot ready"></span><span>Villager review</span><small class="ready-text">Ready</small></div><div class="readiness-row"><span class="status-dot"></span><span>Listing review</span><small>Upcoming</small></div></div></section>
                </div>
                <div class="section-title" id="modules"><h2>Manage your workspace</h2><p>Sections will open as their tools become available.</p></div>
                <section class="modules" aria-label="Planned management sections">
                    <article class="module"><span class="module-icon"><svg class="icon" aria-hidden="true"><use href="#i-map"/></svg></span><div><h3>Villages & categories</h3><p>Organize destinations and experiences.</p></div></article>
                    <article class="module"><span class="module-icon"><svg class="icon" aria-hidden="true"><use href="#i-users"/></svg></span><div><h3>Community approvals</h3><p>Review villagers and their submissions.</p></div></article>
                    <article class="module"><span class="module-icon"><svg class="icon" aria-hidden="true"><use href="#i-chart"/></svg></span><div><h3>Reports & insights</h3><p>Understand activity as records arrive.</p></div></article>
                </section>
                <footer class="footer"><span>{{ config('app.name') }} &middot; Super Admin</span><span>For authorized administration only</span></footer>
            </main>
        </div>
    </div>
</body>
</html>
