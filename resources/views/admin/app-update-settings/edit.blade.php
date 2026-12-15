@extends('admin.layout')
@section('title', 'App Updates')
@section('section-key', 'app-update-settings')
@section('section-title', 'App Settings / App Updates')
@section('content')
<x-admin.page-heading><h1>App Updates</h1><p class="muted">Set the minimum supported app version separately for Android and iOS.</p></x-admin.page-heading>
<div class="admin-card admin-card--compact">
    <form method="post" action="{{ route('admin.app-update-settings.update') }}" class="form admin-form--compact">
        @csrf
        @method('PUT')
        <input type="hidden" name="revision" value="{{ old('revision', $settings->revision) }}">
        @error('revision')<p class="error" role="alert">{{ $message }}</p>@enderror
        <p class="muted">Users below the saved minimum must update before using SETU. Equal or newer versions continue normally.</p>
        <div class="village-form-grid">
            @foreach (['android' => 'Android', 'ios' => 'iOS'] as $platform => $label)
                <div class="admin-form-field">
                    <label for="{{ $platform }}-minimum-version">{{ $label }} minimum version</label>
                    <input id="{{ $platform }}-minimum-version" name="{{ $platform }}_minimum_version" value="{{ old($platform.'_minimum_version', $settings->{$platform.'_minimum_version'}) }}" placeholder="e.g. 1.2.3" maxlength="17" pattern="(0|[1-9][0-9]{0,4})\.(0|[1-9][0-9]{0,4})\.(0|[1-9][0-9]{0,4})" aria-describedby="{{ $platform }}-version-help">
                    <small id="{{ $platform }}-version-help">Applies only to {{ $label }}. Leave empty to remove the update requirement.</small>
                    @error($platform.'_minimum_version')<p class="error" role="alert">{{ $message }}</p>@enderror
                </div>
            @endforeach
            @foreach (['android' => 'Google Play', 'ios' => 'App Store'] as $platform => $label)
                <div class="admin-form-field">
                    <label for="{{ $platform }}-store-url">{{ $label }} app link</label>
                    <input id="{{ $platform }}-store-url" type="url" name="{{ $platform }}_store_url" value="{{ old($platform.'_store_url', $settings->{$platform.'_store_url'}) }}" maxlength="2048" placeholder="{{ $platform === 'android' ? 'https://play.google.com/store/apps/details?id=...' : 'https://apps.apple.com/app/id...' }}">
                    @error($platform.'_store_url')<p class="error" role="alert">{{ $message }}</p>@enderror
                </div>
            @endforeach
        </div>
        <small class="muted">Only set a minimum version already available to your users in the store. Store links are required when a minimum version is set. Use the numeric x.y.z format, such as 1.2.3.</small>
        <div class="actions admin-form-actions"><button class="button" type="submit">Save changes</button></div>
    </form>
</div>
@endsection
