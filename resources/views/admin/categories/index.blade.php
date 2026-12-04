@extends('admin.layout')
@section('title', 'Categories')
@section('section-key', 'categories')
@section('section-title', 'Categories')
@section('content')
<div class="admin-heading"><div><h1>Categories</h1><p class="muted">Manage categories for village experiences.</p></div><a class="button" href="{{ route('admin.categories.create') }}">Add category</a></div>
<div class="admin-card admin-card--list">
    <x-admin.search :action="route('admin.categories.index')" :query="$search" placeholder="Search category name" />
    <x-admin.table class="category-table" :wide="$categories->count() > 0" :headers="['Category', 'Status', 'Actions']" empty-message="No categories found.">
        @foreach ($categories as $category)
            <tr>
                <td>{{ $category->name }}</td>
                <td><span class="badge record-status {{ $category->status === 'active' ? '' : 'retired' }}">{{ $category->status === 'active' ? 'Active' : 'Retired' }}</span></td>
                <td>
                    <div class="row-actions">
                        @if ($category->status === 'active')
                            <a class="row-action" href="{{ route('admin.categories.edit', $category) }}" aria-label="Edit {{ $category->name }}">
                                <svg class="icon" aria-hidden="true"><use href="#i-edit"/></svg>Edit
                            </a>
                            <x-admin.confirm-dialog :action="route('admin.categories.retire', $category)" title="Retire category?" :message="'Retire '.$category->name.'? It will no longer be available for new listings. Its record will be preserved.'" confirm-label="Retire">
                                <x-slot:trigger>
                                    <button class="row-action row-action--disable" type="button" aria-label="Retire {{ $category->name }}">
                                        <svg class="icon" aria-hidden="true"><use href="#i-disable"/></svg>Retire
                                    </button>
                                </x-slot:trigger>
                            </x-admin.confirm-dialog>
                        @else
                            <span class="muted" aria-label="No actions available for retired categories">&mdash;</span>
                        @endif
                    </div>
                </td>
            </tr>
        @endforeach
    </x-admin.table>
    <x-admin.pagination :paginator="$categories" />
</div>
@endsection
