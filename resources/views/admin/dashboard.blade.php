@extends('admin.layout')
@section('title', 'Dashboard')
@section('section-key', 'dashboard')
@section('section-title', 'Dashboard')
@section('content')
<div class="dashboard-overview">
    <div class="page-heading"><div><p class="eyebrow">Super Admin overview</p><h1>Welcome back, {{ $admin->name }}</h1><p>Manage communities, heritage and local enterprises connected through SETU.</p></div></div>
    <section class="hero" aria-labelledby="hero-title">
        <div class="hero-copy"><span class="hero-kicker">Your community workspace</span><h2 id="hero-title">Every village story starts here.</h2><p>Review registrations and listings, manage local experiences, and keep community information up to date.</p><a class="hero-link" href="#attention-title">Review requests <svg class="icon" aria-hidden="true"><use href="#i-arrow"/></svg></a></div>
        <svg class="hero-art" viewBox="0 0 320 185" role="img" aria-label="Illustrated village houses and hills">
            <defs><radialGradient id="hero-glow"><stop offset=".3" stop-color="#ffdf94" stop-opacity=".65"/><stop offset="1" stop-color="#ffdf94" stop-opacity="0"/></radialGradient></defs>
            <circle class="hero-sun" cx="257" cy="32" r="62" fill="url(#hero-glow)"/><circle cx="257" cy="32" r="23" fill="#e7cf87"/>
            <g fill="#ffe9c7">
                @foreach ([[-14, '.2', '46s', '-15s', 1], [20, '.15', '60s', '-41s', .7], [-10, '.17', '53s', '-33s', .55]] as [$y, $fade, $time, $delay, $scale])
                    <g class="hero-cloud" style="--fade:{{ $fade }};--time:{{ $time }};--delay:{{ $delay }}"><path transform="translate(0 {{ $y }}) scale({{ $scale }})" d="M14 36a12 12 0 0 1-1-24 18 18 0 0 1 32-5 15 15 0 0 1 24 6 12 12 0 0 1 17 6 9 9 0 0 1 3 17Z"/></g>
                @endforeach
            </g>
            <g class="hero-birds" fill="none" stroke="#fff0cc" stroke-width="1.8" stroke-linecap="round"><path class="hero-wing" d="M0 14q6-7 11 0q5-7 11 0"/><path class="hero-wing" style="--delay:-.3s" d="M27 3q5-6 9 0q4-6 9 0"/><path class="hero-wing" style="--delay:-.5s" d="M31 25q4-5 8 0q4-5 8 0"/></g>
            <path fill="#a7be8f" d="M-210 187Q-90 172 0 128q64-32 126 4t194-14l60-8v77Z"/><path fill="#799c77" d="M-150 187Q-60 170 0 147q80-29 162 8t158-12l60-10v54Z"/>
            <g fill="#f8e8d7"><circle class="hero-smoke" cx="96" cy="56" r="4"/><circle class="hero-smoke" style="--delay:-2s" cx="96" cy="56" r="4"/><circle class="hero-smoke" style="--delay:-4s" cx="96" cy="56" r="4"/></g>
            <path d="M91 58h10v26H91z" fill="#6b3524"/><path d="M28 185V99l42-34 42 34v86" fill="#e2bc84"/><path d="m16 100 54-48 54 48" fill="#a96040"/><path d="M59 185v-52h23v52" fill="#755140"/><path d="M171 185v-65l40-31 41 31v65" fill="#efcc99"/><path d="m159 121 52-44 53 44" fill="#9d5d42"/><path d="M202 185v-39h20v39" fill="#78563f"/>
            <g fill="#ffd879" stroke="#8a5237" stroke-width="2.5"><circle class="hero-lamp" cx="70" cy="84" r="7"/><circle class="hero-lamp" style="--delay:-2s" cx="211" cy="105" r="6"/></g>
            <g class="hero-tree"><path d="M280 185V93" stroke="#315c3c" stroke-width="9"/><g class="hero-canopy"><circle cx="279" cy="78" r="30" fill="#4d7950"/><circle class="hero-foliage" cx="299" cy="94" r="22" fill="#588358"/></g></g>
            <path class="hero-leaf" d="M262 84q5-6 11 0q-6 5-11 0Z" fill="#8fb878"/><path class="hero-leaf" style="--delay:-3s" d="M272 100q5-6 11 0q-6 5-11 0Z" fill="#e7b765"/><path class="hero-leaf" style="--delay:-5.5s" d="M290 70q5-6 11 0q-6 5-11 0Z" fill="#8fb878"/>
            <path d="M-120 187Q-40 190 0 181q89-20 164 4h216" fill="none" stroke="#d6c59a" stroke-width="8"/>
        </svg>
    </section>
    <div class="section-title"><h2>At a glance</h2><p>Current registrations and review queues.</p></div>
    <section class="metrics" aria-label="Dashboard totals">
        <article class="metric"><span class="metric-icon"><svg class="icon" aria-hidden="true"><use href="#i-users"/></svg></span><p class="metric-value">{{ $pendingVillagerCount }}</p><h3 class="metric-label">Pending enterprise approvals</h3><p class="metric-note"><a href="{{ route('admin.villagers.pending', ['status' => 'pending']) }}">Review pending applications</a></p></article>
        <article class="metric"><span class="metric-icon"><svg class="icon" aria-hidden="true"><use href="#i-list"/></svg></span><p class="metric-value">{{ $pendingListingCount }}</p><h3 class="metric-label">Pending listing approvals</h3><p class="metric-note"><a href="{{ route('admin.pending-listings.index') }}">Review all listing types</a></p></article>
        <article class="metric"><span class="metric-icon"><svg class="icon" aria-hidden="true"><use href="#i-map"/></svg></span><p class="metric-value">{{ $registeredVillagerCount }}</p><h3 class="metric-label">Registered enterprises</h3><p class="metric-note"><a href="{{ route('admin.villagers.index') }}">View all registrations</a></p></article>
        <article class="metric"><span class="metric-icon"><svg class="icon" aria-hidden="true"><use href="#i-users"/></svg></span><p class="metric-value">{{ $registeredTouristCount }}</p><h3 class="metric-label">Registered tourists</h3><p class="metric-note"><a href="{{ route('admin.tourists.index') }}">View all tourists</a></p></article>
    </section>
    <div class="panels">
        <section class="panel" aria-labelledby="attention-title">
            <div class="panel-header"><div><h2 id="attention-title">Needs attention</h2><p>Requests waiting for your decision.</p></div><span class="pending-review-total">{{ $pendingReviewCount }} pending</span></div>
            <div class="dashboard-attention">
                <div class="dashboard-attention-row"><div><h3>{{ $pendingVillagerCount > 0 ? 'Enterprise applications need review' : 'No applications awaiting review' }}</h3><p>{{ $pendingVillagerCount > 0 ? 'Review profiles before approving access.' : 'All enterprise registrations have been reviewed.' }}</p><a href="{{ route('admin.villagers.pending', ['status' => $pendingVillagerCount > 0 ? 'pending' : 'all']) }}">{{ $pendingVillagerCount > 0 ? 'Review applications' : 'View all registrations' }}</a></div><span class="pending-review-total">{{ $pendingVillagerCount }}</span></div>
                <div class="dashboard-attention-row"><div><h3>{{ $pendingListingCount > 0 ? 'Listings need review' : 'No listings awaiting review' }}</h3><p>New and edited listings require approval.</p><a href="{{ route('admin.pending-listings.index') }}">View listing queues</a></div><span class="pending-review-total">{{ $pendingListingCount }}</span></div>
            </div>
        </section>
        <section class="panel" aria-labelledby="listing-reviews">
            <div class="panel-header"><div><h2 id="listing-reviews">Listing approvals</h2><p>Pending requests by listing type.</p></div><span class="pending-review-total">{{ $pendingListingCount }}</span></div>
            <div class="dashboard-review-queues">
                @foreach ($pendingListingCounts as $module => $count)
                    <a href="{{ route('admin.'.$module.'.index', ['status' => 'pending']) }}"><span>{{ $listingLabels[$module] }}</span><span class="{{ $count > 0 ? 'pending-review-total' : 'dashboard-zero-count' }}" aria-label="{{ $count }} pending {{ strtolower($listingLabels[$module]) }}">{{ $count }}</span></a>
                @endforeach
            </div>
        </section>
    </div>
    <div class="section-title" id="modules"><h2>Manage your workspace</h2><p>Open a management section.</p></div>
    <section class="modules" aria-label="Management sections">
        <a class="module" href="{{ route('admin.villages.index') }}"><span class="module-icon"><svg class="icon" aria-hidden="true"><use href="#i-map"/></svg></span><div><h3>Village directory</h3><p>Manage destinations and village information.</p></div></a>
        <a class="module" href="{{ route('admin.villagers.index') }}"><span class="module-icon"><svg class="icon" aria-hidden="true"><use href="#i-users"/></svg></span><div><h3>Community registrations</h3><p>Review enterprises and manage their accounts.</p></div></a>
        {{-- <a class="module" href="{{ route('admin.reports.index') }}"><span class="module-icon"><svg class="icon" aria-hidden="true"><use href="#i-chart"/></svg></span><div><h3>Reports & insights</h3><p>View registration and listing reports.</p></div></a> --}}
    </section>
    <footer class="footer"><span>{{ config('app.name') }} &middot; Super Admin</span><span>For authorized administration only</span></footer>
</div>
@endsection
