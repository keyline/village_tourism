@extends('admin.layout')
@section('title', 'Listing Category Master')
@section('section-key', 'categories')
@section('section-title', 'Listing Category Master')
@section('content')
<x-admin.page-heading>
    <h1>Listing Category Master</h1><p class="muted">Manage availability of the four listing categories.</p>
</x-admin.page-heading>
<div class="admin-card admin-card--list">
    <x-admin.search :action="route('admin.categories.index')" :query="$search" placeholder="Search category name" />
    <x-admin.table class="category-table" :wide="$categories->count() > 0" :headers="['S. No.', 'Category', 'Status', 'Actions']" empty-message="No categories found.">
        @foreach ($categories as $category)
            <tr>
                <td>{{ $categories->firstItem() + $loop->index }}</td>
                <td>{{ $category->name }}</td>
                <td><span class="badge record-status {{ $category->status === 'active' ? '' : 'retired' }}">{{ $category->status === 'active' ? 'Active' : 'Inactive' }}</span></td>
                <td>
                    <div class="row-actions">
                        @if ($category->status === 'active')
                            <x-admin.confirm-dialog :action="route('admin.categories.retire', $category)" title="Deactivate category?" :message="'Deactivate '.$category->name.'? It will no longer be available for new listings. You can activate it again later.'" confirm-label="Deactivate">
                                <x-slot:trigger>
                                    <button class="row-action row-action--disable" type="button" aria-label="Deactivate {{ $category->name }}">
                                        <svg class="icon" aria-hidden="true"><use href="#i-disable"/></svg>Deactivate
                                    </button>
                                </x-slot:trigger>
                            </x-admin.confirm-dialog>
                        @else
                            <x-admin.confirm-dialog :action="route('admin.categories.enable', $category)" title="Activate category?" :message="'Activate '.$category->name.'? It will be available for new listings again.'" confirm-label="Activate">
                                <x-slot:trigger><button class="row-action row-action--enable" type="button" aria-label="Activate {{ $category->name }}"><svg class="icon" aria-hidden="true"><use href="#i-enable"/></svg>Activate</button></x-slot:trigger>
                            </x-admin.confirm-dialog>
                        @endif
                    </div>
                </td>
            </tr>
        @endforeach
    </x-admin.table>
    <x-admin.pagination :paginator="$categories" />
</div>
@endsection
