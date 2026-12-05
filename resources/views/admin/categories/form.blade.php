@extends('admin.layout')
@section('title', isset($category) ? 'Edit category' : 'Add category')
@section('section-key', 'categories')
@section('section-title', 'Categories')
@section('content')
<div class="admin-heading admin-heading--form"><div><h1>{{ isset($category) ? 'Edit category' : 'Add category' }}</h1><p class="muted">Name the category and choose where villagers can use it.</p></div><a href="{{ route('admin.categories.index') }}">Back to categories</a></div>
<div class="admin-card admin-card--form"><form class="form" method="post" action="{{ isset($category) ? route('admin.categories.update', $category) : route('admin.categories.store') }}">
    @csrf
    @if (isset($category)) @method('PUT') @endif
    <x-admin.form-field name="name" label="Category name" :value="$category->name ?? null" maxlength="100" required />
    @include('admin.categories.listing-types-field')
    <div class="actions"><button class="button" type="submit">{{ isset($category) ? 'Save changes' : 'Add category' }}</button><a class="button secondary" href="{{ route('admin.categories.index') }}">Cancel</a></div>
</form></div>
@endsection
