@extends('admin.layout')
@section('title', isset($banner) ? 'Edit app banner' : 'Add app banner')
@section('section-key', 'app-banners')
@section('section-title', 'App Settings / Banners')
@section('content')
@php
    $selectedBannerState = (string) old('state_id', $banner->state_id ?? '');
    $previewState = $states->firstWhere('id', (int) $selectedBannerState)?->name ?? 'Jharkhand';
    $previewRegion = strtolower($previewState);
@endphp
<x-admin.page-heading :back-url="route('admin.app-banners.index')" back-label="Back to banners">
    <h1>{{ isset($banner) ? 'Edit app banner' : 'Add app banner' }}</h1><p class="muted">Set the image, message and destination for a Tourist Explore banner.</p>
</x-admin.page-heading>
<div class="app-banner-editor">
    <div class="admin-card admin-card--compact">
        <form class="form admin-form--compact" method="post" enctype="multipart/form-data" data-banner-editor action="{{ isset($banner) ? route('admin.app-banners.update', $banner) : route('admin.app-banners.store') }}">
            @csrf
            @if (isset($banner)) @method('PUT') <input type="hidden" name="version" value="{{ $banner->version }}"> @endif
            @if ($errors->any())<div class="admin-form-errors" role="alert"><strong>Check the banner details.</strong><ul>@foreach ($errors->all() as $error)<li>{{ $error }}</li>@endforeach</ul></div>@endif
            <div class="admin-form-field">
                <label for="banner-image">Banner image{{ isset($banner) ? ' (leave empty to keep the current image)' : '' }}</label>
                <input id="banner-image" type="file" name="image" accept="image/jpeg,image/png,image/webp" @required(!isset($banner)) aria-describedby="banner-image-help" data-banner-image>
                <small class="muted" id="banner-image-help">JPG, PNG or WebP, up to 5 MB and 40 megapixels. A landscape image around 1200 x 675 works best.</small>
            </div>
            <div class="admin-form-field">
                <label for="banner-state">Show in state</label>
                <select id="banner-state" name="state_id" data-banner-state-target aria-describedby="banner-state-help">
                    <option value="" @selected($selectedBannerState === '')>Both</option>
                    @foreach ($states as $state)
                        <option value="{{ $state->id }}" data-preview-region="{{ strtolower($state->name) }}" @selected($selectedBannerState === (string) $state->id)>{{ $state->name }}{{ $state->status === 'active' ? '' : ' (inactive)' }}</option>
                    @endforeach
                </select>
                <small class="muted" id="banner-state-help">Both shows this banner in Jharkhand and Odisha. Choose a state for regional content.</small>
            </div>
            <x-admin.form-field name="eyebrow" label="Small heading (optional)" :value="$banner->eyebrow ?? null" maxlength="40" placeholder="e.g. CLOSER TO THE ROOTS" data-banner-field="eyebrow" />
            <div class="admin-form-field"><label for="banner-title">Headline</label><textarea id="banner-title" name="title" rows="2" maxlength="80" required data-banner-field="title">{{ old('title', $banner->title ?? '') }}</textarea><small class="muted">Keep it short. The app shows up to two lines.</small></div>
            <x-admin.form-field name="tagline" label="Tagline (optional)" :value="$banner->tagline ?? null" maxlength="140" data-banner-field="tagline" /><small class="muted">Used as the banner accessibility description in the regional app design.</small>
            <x-admin.form-field name="button_text" label="Button text" :value="$banner->button_text ?? null" maxlength="40" required data-banner-field="button" />
            <div class="admin-form-field"><label for="banner-destination">Button opens</label><select id="banner-destination" name="destination" required>@foreach ($destinations as $value => $label)<option value="{{ $value }}" @selected(old('destination', $banner->destination ?? 'villages') === $value)>{{ $label }}</option>@endforeach</select></div>
            <div class="form-grid two">
                <x-admin.form-field name="sort_order" label="Display order" type="number" :value="$banner->sort_order ?? 0" min="0" max="65535" required />
                <div class="admin-form-field"><label for="banner-status">Visibility</label><select id="banner-status" name="status" required><option value="active" @selected(old('status', $banner->status ?? 'active') === 'active')>Active</option><option value="inactive" @selected(old('status', $banner->status ?? 'active') === 'inactive')>Inactive</option></select></div>
            </div>
            <small class="muted">Lower orders appear first. Equal orders show state-specific banners before Both, then earlier-created banners first. Inactive banners are hidden from the app.</small>
            <div class="actions admin-form-actions"><a class="button secondary" href="{{ route('admin.app-banners.index') }}">Cancel</a><button class="button" type="submit">{{ isset($banner) ? 'Save changes' : 'Add banner' }}</button></div>
        </form>
    </div>
    <aside class="admin-card admin-card--compact app-banner-preview-panel" aria-label="Banner preview">
        <h2>App preview</h2><p class="muted">The preview follows the assigned state. For Both, you can preview either state. Images crop to fill, and text may wrap differently on a phone.</p>
        <div class="admin-form-field"><label for="preview-state">Preview state</label><select id="preview-state" data-preview-state-select @disabled($selectedBannerState !== '')><option value="jharkhand" @selected($previewRegion === 'jharkhand')>Jharkhand</option><option value="odisha" @selected($previewRegion === 'odisha')>Odisha</option></select></div>
        <div class="app-state-preview" data-region="{{ $previewRegion }}" data-banner-state-preview>
        <x-admin.app-preview-header :state="$previewState" />
        <div class="app-banner-preview">
            <img data-banner-preview-image @if (isset($banner)) src="{{ route('admin.app-banners.image', ['appBanner' => $banner, 'v' => $banner->version]) }}" @else hidden @endif alt="">
            <div class="app-banner-preview-content"><small data-banner-preview="eyebrow">{{ old('eyebrow', $banner->eyebrow ?? '') }}</small><strong data-banner-preview="title">{{ old('title', $banner->title ?? 'Your banner headline') }}</strong><p data-banner-preview="tagline">{{ old('tagline', $banner->tagline ?? '') }}</p><span data-banner-preview="button">{{ old('button_text', $banner->button_text ?? 'Discover villages') }}</span></div>
        </div>
        <div class="app-preview-paper app-banner-art"><img class="app-banner-art--jharkhand" src="{{ asset('images/admin/xd-jharkhand-elephant.webp') }}" width="120" height="105" alt=""><img class="app-banner-art--odisha" src="{{ asset('images/admin/xd-odisha-wheel.svg') }}" width="120" height="105" alt=""></div>
        <p class="app-preview-paper app-preview-caption">Nearby attractions<br><small>In <span data-banner-state-caption>{{ $previewState }}</span></small></p>
        </div>
    </aside>
</div>
<script src="{{ asset('app-banner-editor.js') }}?v={{ filemtime(public_path('app-banner-editor.js')) }}" defer></script>
@endsection
