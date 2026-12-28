@extends('admin.layout')
@section('title', 'Action could not be completed')
@section('section-key', $module)
@section('section-title', 'Master')
@section('content')
<x-admin.page-heading :back-url="$indexUrl" back-label="Back to Master list">
    <h1>Action could not be completed</h1>
    <p role="alert">{{ $message }}</p>
</x-admin.page-heading>
<div class="admin-card admin-card--compact">
    @if ($entries !== [])
        <h2>Your unsaved entries</h2>
        <dl class="registration-details">
            @foreach ($entries as $field => $value)
                <div><dt>{{ Str::headline($field) }}</dt><dd>{{ is_array($value) ? implode(', ', Illuminate\Support\Arr::flatten($value)) : $value }}</dd></div>
            @endforeach
        </dl>
    @endif
    <a class="button" href="{{ $indexUrl }}">Return to Master list</a>
</div>
@endsection
