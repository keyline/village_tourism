@extends('admin.layout')
@section('title', isset($tourist) ? 'Edit tourist' : 'Add tourist')
@section('section-key', 'tourists')
@section('section-title', 'Tourists')
@section('content')
<x-admin.page-heading :back-url="isset($tourist) ? route('admin.tourists.show', $tourist) : route('admin.tourists.index')" back-label="Back to tourists">
    <h1>{{ isset($tourist) ? 'Edit tourist' : 'Add tourist' }}</h1><p class="muted">Manage tourist details and their user account.</p>
</x-admin.page-heading>
<div class="admin-card admin-card--compact"><form class="form admin-form--compact" method="post" action="{{ isset($tourist) ? route('admin.tourists.update', $tourist) : route('admin.tourists.store') }}">
    @csrf
    @if ($errors->any())<div class="admin-form-errors" role="alert"><strong>Changes were not saved.</strong> Please correct the highlighted fields below.</div>@endif
    @if (isset($tourist)) @method('PUT')<input type="hidden" name="version" value="{{ $tourist->version }}"> @endif
    <div class="admin-form-grid">
    <x-admin.form-field name="name" label="Tourist name" autocomplete="name" :value="$tourist->user->name ?? null" maxlength="255" required />
    <x-admin.form-field name="email" label="Email" type="email" autocomplete="email" :value="$tourist->user->email ?? null" maxlength="255" required />
    <x-admin.form-field name="phone" label="Phone number (optional)" type="tel" inputmode="numeric" autocomplete="tel" :value="$tourist->phone ?? null" maxlength="10" :pattern="\App\Rules\PhoneNumber::HTML_PATTERN" :title="\App\Rules\PhoneNumber::MESSAGE" />
    <div class="admin-form-field"><label for="tourist-address">Address (optional)</label><textarea id="tourist-address" name="address" rows="2" maxlength="1000" autocomplete="street-address" aria-invalid="{{ $errors->has('address') ? 'true' : 'false' }}" @error('address') aria-describedby="tourist-address-error" @enderror>{{ old('address', $tourist->address ?? '') }}</textarea>@error('address')<p id="tourist-address-error" role="alert">{{ $message }}</p>@enderror</div>
    </div>
    <div class="actions admin-form-actions"><a class="button secondary" href="{{ route('admin.tourists.index') }}">Cancel</a><button class="button" type="submit">{{ isset($tourist) ? 'Save changes' : 'Add tourist' }}</button></div>
</form></div>
<style>.admin-form-errors{padding:12px 14px;border:1px solid #b44848;border-radius:8px;background:#fff1f1;color:#852a2a}</style>
@endsection
