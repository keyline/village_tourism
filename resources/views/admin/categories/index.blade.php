@extends('admin.layout')
@section('title', 'Categories')
@section('section-key', 'categories')
@section('section-title', 'Categories')
@section('content')
<div class="admin-heading"><div><h1>Categories</h1><p class="muted">Manage categories for village experiences.</p></div><a class="button" href="{{ route('admin.categories.create') }}">Add category</a></div>
<div class="admin-card admin-card--list">
    <x-admin.search :action="route('admin.categories.index')" :query="$search" placeholder="Search category name" />
    <x-admin.table class="category-table" :wide="$categories->count() > 0" :headers="['Category', 'Listing types', 'Status', 'Actions']" empty-message="No categories found.">
        @foreach ($categories as $category)
            <tr>
                <td>{{ $category->name }}</td>
                <td><div class="category-type-badges">
                    @foreach ($category->listing_types ?? [] as $type)
                        <span class="badge">{{ $listingTypes[$type] ?? $type }}</span>
                    @endforeach
                </div></td>
                <td><span class="badge record-status {{ $category->status === 'active' ? '' : 'inactive' }}">{{ $category->status === 'active' ? 'Active' : 'Inactive' }}</span></td>
                <td>@include('admin.categories.actions')</td>
            </tr>
        @endforeach
    </x-admin.table>
    <x-admin.pagination :paginator="$categories" />
</div>
@endsection
