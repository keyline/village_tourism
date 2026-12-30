<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><title>@yield('title') | {{ config('app.name') }}</title>
    <x-brand-head />
@if (request()->attributes->get('admin_identity'))
<meta name="admin-session" data-refresh-url="{{ route('admin.refresh') }}" data-login-url="{{ route('admin.login') }}" data-expires-in="{{ max(0, request()->attributes->get('admin_identity')['exp'] - now()->timestamp) }}" data-csrf-token="{{ csrf_token() }}">
<script src="{{ asset('admin-session.js') }}?v={{ filemtime(public_path('admin-session.js')) }}" defer></script>
@endif
@include('admin.partials.styles')
<link rel="stylesheet" href="{{ asset('admin-pages.css') }}?v={{ filemtime(public_path('admin-pages.css')) }}">
<x-admin.theme-head />
<link rel="stylesheet" href="{{ asset('admin-effects.css') }}?v={{ filemtime(public_path('admin-effects.css')) }}">
</head><body class="admin-ui">
@include('admin.partials.icons')
<div class="shell">
<x-admin.sidebar :admin="$admin" :active="trim($__env->yieldContent('section-key'))" />
<div class="workspace">
<div class="workspace-backdrop" aria-hidden="true"><span class="glow"></span><span class="glow"></span><span class="glow"></span><span class="ring"></span><span class="ring"></span><span class="ring"></span>@for ($speck = 0; $speck < 9; $speck++)<span class="speck"></span>@endfor</div>
<header class="topbar">
                <div class="topbar-inner">
                <x-admin.mobile-navigation :active="trim($__env->yieldContent('section-key'))" />
                <div class="mobile-brand"><x-brand compact /></div>
                <div class="breadcrumb"><span>Workspace</span><span aria-hidden="true">/</span><strong>@yield('section-title')</strong></div>
                <div class="top-actions">
                    @include('admin.partials.pending-reviews')
                    <span class="secure-pill"><svg class="icon" aria-hidden="true"><use href="#i-shield"/></svg>Secure session</span>
                    <x-admin.confirm-dialog :action="route('admin.logout')" title="Log out?" message="You will need to sign in again to access the dashboard." confirm-label="Log out">
                        <x-slot:trigger><button class="logout" type="button" aria-label="Log out"><svg class="icon" aria-hidden="true"><use href="#i-logout"/></svg><span>Log out</span></button></x-slot:trigger>
                    </x-admin.confirm-dialog>
                </div>
                </div>
            </header>
<main class="content"><x-admin.flash />@yield('content')</main></div></div><script src="{{ asset('admin-pending-reviews.js') }}?v={{ filemtime(public_path('admin-pending-reviews.js')) }}" defer></script><script src="{{ asset('admin-app-preview.js') }}?v={{ filemtime(public_path('admin-app-preview.js')) }}" defer></script><script src="{{ asset('admin-effects.js') }}?v={{ filemtime(public_path('admin-effects.js')) }}" defer></script></body></html>

