@extends('admin.layout')
@section('title', 'Product Category Master')
@section('section-key', 'product-categories')
@section('section-title', 'Product Category Master')
@section('content')
<x-admin.page-heading>
    <h1>Product Category Master</h1><p class="muted">Manage local product categories.</p>
    <x-slot:actions><a class="button" href="{{ route('admin.product-categories.create') }}">Add category</a></x-slot:actions>
</x-admin.page-heading>
<div class="admin-card admin-card--list">
    <x-admin.search :action="route('admin.product-categories.index')" :query="$search" placeholder="Search product category" />
    <x-admin.table :headers="['S. No.', 'Name', 'Status', 'Actions']" empty-message="No product categories found.">
        @foreach ($types as $type)
            <tr>
                <td>{{ $types->firstItem() + $loop->index }}</td>
                <td>{{ $type->name }}</td>
                <td><span class="badge record-status {{ $type->status === 'active' ? '' : 'inactive' }}">{{ $type->status === 'active' ? 'Active' : 'Inactive' }}</span></td>
                <td><div class="row-actions">
                    @if ($type->status === 'active')
                        <a class="row-action" href="{{ route('admin.product-categories.edit', $type) }}" aria-label="Edit {{ $type->name }}"><svg class="icon" aria-hidden="true"><use href="#i-edit"/></svg>Edit</a>
                        <x-admin.confirm-dialog :action="route('admin.product-categories.disable', $type)" title="Deactivate product category?" :message="'Deactivate '.$type->name.'? You can activate it again later.'" confirm-label="Deactivate"><x-slot:trigger><button class="row-action row-action--disable" type="button" aria-label="Deactivate {{ $type->name }}"><svg class="icon" aria-hidden="true"><use href="#i-disable"/></svg>Deactivate</button></x-slot:trigger></x-admin.confirm-dialog>
                    @else
                        <x-admin.confirm-dialog :action="route('admin.product-categories.enable', $type)" title="Activate product category?" :message="'Activate '.$type->name.'? It will be active again.'" confirm-label="Activate"><x-slot:trigger><button class="row-action row-action--enable" type="button" aria-label="Activate {{ $type->name }}"><svg class="icon" aria-hidden="true"><use href="#i-enable"/></svg>Activate</button></x-slot:trigger></x-admin.confirm-dialog>
                    @endif
                </div></td>
            </tr>
        @endforeach
    </x-admin.table>
    <x-admin.pagination :paginator="$types" />
</div>
@endsection

