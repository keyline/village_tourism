@extends('admin.layout')
@section('title', isset($type) ? 'Edit product category' : 'Add product category')
@section('section-key', 'product-categories')
@section('section-title', 'Product Category Master')
@section('content')
<x-admin.page-heading :back-url="route('admin.product-categories.index')" back-label="Back to categories">
    <h1>{{ isset($type) ? 'Edit product category' : 'Add product category' }}</h1><p class="muted">Enter one product category name.</p>
</x-admin.page-heading>
<div class="admin-card admin-card--compact"><form class="form admin-form--compact" method="post" action="{{ isset($type) ? route('admin.product-categories.update', $type) : route('admin.product-categories.store') }}">
    @csrf
    @if (isset($type)) @method('PUT') @endif
    <x-admin.form-field name="name" label="Category name" :value="$type->name ?? null" maxlength="100" required />
    <div class="actions admin-form-actions"><a class="button secondary" href="{{ route('admin.product-categories.index') }}">Cancel</a><button class="button" type="submit">{{ isset($type) ? 'Save changes' : 'Add category' }}</button></div>
</form></div>
@endsection

