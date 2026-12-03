<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><title>@yield('title') | Village Tourism</title>
@include('admin.partials.styles')
<style>
    .admin-heading{display:flex;align-items:center;justify-content:space-between;gap:15px;flex-wrap:wrap;margin-bottom:24px}
    .admin-card{background:#fff;border:1px solid #e7ebe3;border-radius:14px;padding:24px;box-shadow:0 5px 18px #193d2610}
    .button{display:inline-block;padding:10px 16px;border:0;border-radius:8px;background:#285b3c;color:#fff;text-decoration:none;font:inherit;cursor:pointer}
    .button.secondary{background:#eef3ec;color:#285b3c}.button.danger{background:#9a4338}
    .actions{display:flex;gap:8px;align-items:center;flex-wrap:wrap}.form{display:grid;gap:18px;max-width:650px}
    .muted{color:#738577}.badge{display:inline-block;padding:5px 9px;border-radius:20px;background:#e7f3e8;color:#315d3c}.badge.retired{background:#f0eeea;color:#71675e}
    @media(max-width:750px){.admin-card{padding:17px}}
</style>
</head><body>
@include('admin.partials.icons')
<div class="shell">
<x-admin.sidebar :admin="$admin" :active="trim($__env->yieldContent('section-key'))" />
<div class="workspace">
<header class="topbar">
                <x-admin.mobile-navigation :active="trim($__env->yieldContent('section-key'))" />
                <div class="mobile-brand"><span class="brand-mark"><svg class="icon" aria-hidden="true"><use href="#i-home"/></svg></span>village tourism</div>
                <div class="breadcrumb"><span>Workspace</span><span aria-hidden="true">/</span><strong>@yield('section-title')</strong></div>
                <div class="top-actions">
                    <span class="secure-pill"><svg class="icon" aria-hidden="true"><use href="#i-shield"/></svg>Secure session</span>
                    <x-admin.confirm-dialog :action="route('admin.logout')" title="Log out?" message="You will need to sign in again to access the dashboard." confirm-label="Log out">
                        <x-slot:trigger><button class="logout" type="button" aria-label="Log out"><svg class="icon" aria-hidden="true"><use href="#i-logout"/></svg><span>Log out</span></button></x-slot:trigger>
                    </x-admin.confirm-dialog>
                </div>
            </header>
<main class="content"><x-admin.flash />@yield('content')</main></div></div></body></html>

