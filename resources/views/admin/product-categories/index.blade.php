@extends('admin.layout')
@section('title', 'Product/Service Category')
@section('section-key', 'product-categories')
@section('section-title', 'Product/Service Category')
@section('content')
<x-admin.page-heading>
    <h1>Product/Service Category</h1><p class="muted">Manage product/service categories.</p>
    <x-slot:actions><a class="button" href="{{ route('admin.product-categories.create') }}">Add Product/Service Category</a></x-slot:actions>
</x-admin.page-heading>
<div class="admin-card admin-card--list">
    <x-admin.search :action="route('admin.product-categories.index')" :query="$search" placeholder="Search product/service category" />
    <x-admin.table :headers="['S. No.', 'Name', 'Status', 'Actions']" empty-message="No product/service categories found.">
        @foreach ($types as $type)
            <tr>
                <td>{{ $types->firstItem() + $loop->index }}</td>
                <td>{{ $type->name }}</td>
                <td><span class="badge record-status {{ $type->status === 'active' ? '' : 'inactive' }}">{{ $type->status === 'active' ? 'Active' : 'Inactive' }}</span></td>
                <td><div class="row-actions">
                    @if ($type->status === 'active')
                        <a class="row-action" href="{{ route('admin.product-categories.edit', $type) }}" aria-label="Edit {{ $type->name }}"><svg class="icon" aria-hidden="true"><use href="#i-edit"/></svg>Edit</a>
                        <x-admin.confirm-dialog :action="route('admin.product-categories.disable', $type)" title="Deactivate Product/Service Category?" :message="'Deactivate '.$type->name.'? You can activate it again later.'" confirm-label="Deactivate"><x-slot:trigger><button class="row-action row-action--disable" type="button" aria-label="Deactivate {{ $type->name }}"><svg class="icon" aria-hidden="true"><use href="#i-disable"/></svg>Deactivate</button></x-slot:trigger></x-admin.confirm-dialog>
                    @else
                        <x-admin.confirm-dialog :action="route('admin.product-categories.enable', $type)" title="Activate Product/Service Category?" :message="'Activate '.$type->name.'? It will be active again.'" confirm-label="Activate"><x-slot:trigger><button class="row-action row-action--enable" type="button" aria-label="Activate {{ $type->name }}"><svg class="icon" aria-hidden="true"><use href="#i-enable"/></svg>Activate</button></x-slot:trigger></x-admin.confirm-dialog>
                    @endif
                </div></td>
            </tr>
        @endforeach
    </x-admin.table>
    <x-admin.pagination :paginator="$types" />
</div>
@endsection

