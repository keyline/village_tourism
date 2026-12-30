@extends('admin.layout')
@section('title', isset($type) ? 'Edit Product/Service Category' : 'Add Product/Service Category')
@section('section-key', 'product-categories')
@section('section-title', 'Product/Service Category')
@section('content')
<x-admin.page-heading :back-url="route('admin.product-categories.index')" back-label="Back to Product/Service Category">
    <h1>{{ isset($type) ? 'Edit Product/Service Category' : 'Add Product/Service Category' }}</h1><p class="muted">Enter one product/service category name.</p>
</x-admin.page-heading>
<div class="admin-card admin-card--compact"><form class="form admin-form--compact" method="post" action="{{ isset($type) ? route('admin.product-categories.update', $type) : route('admin.product-categories.store') }}">
    @csrf
    @if (isset($type)) @method('PUT') <x-admin.master-version :record="$type" /> @endif
    <x-admin.form-field name="name" label="Product/Service Category name" :value="$type->name ?? null" maxlength="100" required />
    <div class="actions admin-form-actions"><a class="button secondary" href="{{ route('admin.product-categories.index') }}">Cancel</a><button class="button" type="submit">{{ isset($type) ? 'Save changes' : 'Add Product/Service Category' }}</button></div>
</form></div>
@endsection

