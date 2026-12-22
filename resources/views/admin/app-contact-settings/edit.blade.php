@extends('admin.layout')
@section('title', 'Contact details')
@section('section-key', 'app-contact-settings')
@section('section-title', 'App Settings / Contact details')
@section('content')
<x-admin.page-heading><h1>Contact details</h1><p class="muted">Public SETU support contacts used when a listing has no contact number or eligible host.</p></x-admin.page-heading>
<div class="admin-card admin-card--compact">
    <form method="post" action="{{ route('admin.app-contact-settings.update') }}" class="form admin-form--compact">
        @csrf
        @method('PUT')
        <label class="admin-form-field">Team name<input name="name" value="{{ old('name', $contact->name) }}" maxlength="100" required></label>
        @error('name')<p class="error" role="alert">{{ $message }}</p>@enderror
        <label class="admin-form-field">Public support email (optional)<input type="email" name="email" value="{{ old('email', $contact->email) }}" maxlength="255"></label>
        @error('email')<p class="error" role="alert">{{ $message }}</p>@enderror
        <label class="admin-form-field">Public support phone (optional)<input type="tel" inputmode="numeric" name="phone" value="{{ old('phone', $contact->phone) }}" maxlength="10" pattern="{{ \App\Rules\PhoneNumber::HTML_PATTERN }}" title="{{ \App\Rules\PhoneNumber::MESSAGE }}"></label>
        @error('phone')<p class="error" role="alert">{{ $message }}</p>@enderror
        <small class="muted">Enter a 10-digit Indian mobile number starting with 6, 7, 8, or 9. These details are public in the app. Your admin sign-in details are managed separately. Enquiries still reach the admin inbox if these fields are empty.</small>
        <div class="actions admin-form-actions"><button class="button" type="submit">Save changes</button></div>
    </form>
</div>
@endsection
