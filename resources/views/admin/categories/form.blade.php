@extends('admin.layout')
@section('title', isset($category) ? 'Edit category' : 'Add category')
@section('section-key', 'categories')
@section('section-title', 'Listing Category Master')
@section('content')
<x-admin.page-heading :back-url="route('admin.categories.index')" back-label="Back to categories">
    <h1>{{ isset($category) ? 'Edit category' : 'Add category' }}</h1><p class="muted">Enter a listing category name.</p>
</x-admin.page-heading>
<div class="admin-card admin-card--compact"><form class="form admin-form--compact" method="post" action="{{ isset($category) ? route('admin.categories.update', $category) : route('admin.categories.store') }}">
    @csrf
    @if (isset($category)) @method('PUT') @endif
    <x-admin.form-field name="name" label="Category name" :value="$category->name ?? null" maxlength="100" required />
    <div class="actions admin-form-actions"><a class="button secondary" href="{{ route('admin.categories.index') }}">Cancel</a><button class="button" type="submit">{{ isset($category) ? 'Save changes' : 'Add category' }}</button></div>
</form></div>
@endsection
