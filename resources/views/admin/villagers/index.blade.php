@extends('admin.layout')
@section('title', 'Villagers')
@section('section-key', 'villagers')
@section('section-title', 'Villagers')
@section('content')
<div class="admin-heading"><div><h1>Villagers</h1><p class="muted">Search registrations and review account status.</p></div><div class="actions"><a class="button" href="{{ route('admin.villagers.create') }}">Add villager</a><a href="{{ route('admin.villagers.pending') }}">Pending registrations</a></div></div>
<div class="admin-card">
    <form method="get" action="{{ route('admin.villagers.index') }}" class="directory-filters" role="search">
        <label>Search<input type="search" name="search" value="{{ $search }}" maxlength="100" placeholder="Name, address, phone or village"></label>
        <label>Status<select name="status"><option value="">All statuses</option>@foreach (['pending' => 'Pending', 'approved' => 'Approved', 'rejected' => 'Rejected', 'deactivated' => 'Deactivated'] as $value => $label)<option value="{{ $value }}" @selected($status === $value)>{{ $label }}</option>@endforeach</select></label>
        <label>Village<select name="village"><option value="">All villages</option>@foreach ($villages as $village)<option value="{{ $village->id }}" @selected((string) $villageId === (string) $village->id)>{{ $village->name }} — {{ $village->district }}, {{ $village->state }}</option>@endforeach</select></label>
        <button class="button" type="submit">Apply filters</button><a href="{{ route('admin.villagers.index') }}">Clear</a>
    </form>
    <x-admin.table :headers="['Name', 'Address', 'Phone', 'Village', 'Status', 'Actions']" empty-message="No villagers match these filters.">
        @foreach ($registrations as $registration)
            <tr>
                <td>{{ $registration->user->name }}</td>
                <td>{{ $registration->address }}</td>
                <td>{{ $registration->phone }}</td>
                <td>{{ $registration->villages->isNotEmpty() ? $registration->villages->pluck('name')->join(', ') : $registration->village->name }}<br><span class="muted">Primary: {{ $registration->village->name }}</span></td>
                <td><span class="badge {{ $registration->user->is_active ? '' : 'retired' }}">{{ $registration->user->is_active ? ucfirst($registration->approval_status) : 'Deactivated' }}</span></td>
                <td><a href="{{ route('admin.villagers.show', $registration) }}">View details</a></td>
            </tr>
        @endforeach
    </x-admin.table>
    <x-admin.pagination :paginator="$registrations" />
</div>
<style>.directory-filters{display:flex;align-items:end;flex-wrap:wrap;gap:12px;margin-bottom:22px}.directory-filters label{display:grid;gap:6px;min-width:175px;flex:1;color:#365342;font-size:.85rem;font-weight:700}.directory-filters input,.directory-filters select{width:100%;min-height:41px;padding:9px 11px;border:1px solid #bbcbbb;border-radius:8px;background:#fff;color:#24382f;font:inherit}.directory-filters a{padding:10px;color:#285b3c}</style>
@endsection
