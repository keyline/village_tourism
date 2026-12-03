@extends('admin.layout')
@section('title', 'Categories')
@section('section-key', 'categories')
@section('section-title', 'Categories')
@section('content')
<div class="admin-heading"><div><h1>Categories</h1><p class="muted">Manage categories and preserve retired records.</p></div><a class="button" href="{{ route('admin.categories.create') }}">Add category</a></div>
<div class="admin-card">
    <x-admin.search :action="route('admin.categories.index')" :query="$search" placeholder="Search categories" />
    <div style="height:20px"></div>
    <x-admin.table :headers="['Category', 'Status', 'Actions']" empty-message="No categories found.">
        @foreach ($categories as $category)
            <tr><td>{{ $category->name }}</td><td><span class="badge {{ $category->status === 'retired' ? 'retired' : '' }}">{{ ucfirst($category->status) }}</span></td><td><div class="actions">@if ($category->status === 'active')<a href="{{ route('admin.categories.edit', $category) }}">Edit</a><x-admin.confirm-dialog :action="route('admin.categories.retire', $category)" title="Retire category?" :message="'Retire '.$category->name.'? Its record will be preserved.'" confirm-label="Retire"><x-slot:trigger><button class="button danger" type="button">Retire</button></x-slot:trigger></x-admin.confirm-dialog>@else<span class="muted">Retired</span>@endif</div></td></tr>
        @endforeach
    </x-admin.table>
    <x-admin.pagination :paginator="$categories" />
</div>
@endsection
