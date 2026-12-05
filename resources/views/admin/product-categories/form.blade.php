@extends('admin.layout')
@section('title', isset($type) ? 'Edit product category' : 'Add product category')
@section('section-key', 'product-categories')
@section('section-title', 'Product Category Master')
@section('content')
<div class="admin-heading admin-heading--form"><div><h1>{{ isset($type) ? 'Edit product category' : 'Add product category' }}</h1><p class="muted">Enter one product category name.</p></div><a href="{{ route('admin.product-categories.index') }}">Back to categories</a></div>
<div class="admin-card admin-card--form"><form class="form" method="post" action="{{ isset($type) ? route('admin.product-categories.update', $type) : route('admin.product-categories.store') }}">
    @csrf
    @if (isset($type)) @method('PUT') @endif
    <x-admin.form-field name="name" label="Category name" :value="$type->name ?? null" maxlength="100" required />
    <div class="actions"><button class="button" type="submit">{{ isset($type) ? 'Save changes' : 'Add category' }}</button><a class="button secondary" href="{{ route('admin.product-categories.index') }}">Cancel</a></div>
</form></div>
@endsection

