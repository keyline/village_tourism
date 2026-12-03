@extends('admin.layout')
@section('title', isset($village) ? 'Edit village' : 'Add village')
@section('section-key', 'villages')
@section('section-title', 'Villages')
@section('content')
<div class="admin-heading"><div><h1>{{ isset($village) ? 'Edit village' : 'Add village' }}</h1><p class="muted">Enter the village and its geographic area.</p></div><a href="{{ route('admin.villages.index') }}">Back to villages</a></div>
<div class="admin-card"><form class="form" method="post" action="{{ isset($village) ? route('admin.villages.update', $village) : route('admin.villages.store') }}">
    @csrf
    @if (isset($village)) @method('PUT') @endif
    @php($selectedState = old('state', $village->state ?? ''))
    @php($selectedDistrict = old('district', $village->district ?? ''))
    <div class="admin-form-field"><label for="village-state">State / Union Territory</label>
        <select id="village-state" name="state" required aria-invalid="{{ $errors->has('state') ? 'true' : 'false' }}" @if ($errors->has('state')) aria-describedby="village-state-error" @endif>
            <option value="">Choose a state or union territory</option>
            @foreach ($geography as $state => $districts)
                <option value="{{ $state }}" @selected($selectedState === $state)>{{ $state }}</option>
            @endforeach
        </select>
        @error('state')<p id="village-state-error" role="alert">{{ $message }}</p>@enderror
    </div>
    <div class="admin-form-field"><label for="village-district">District</label>
        <select id="village-district" name="district" required aria-invalid="{{ $errors->has('district') ? 'true' : 'false' }}" @if ($errors->has('district')) aria-describedby="village-district-error" @endif>
            <option value="">Choose a district</option>
            @foreach ($geography[$selectedState] ?? [] as $district)
                <option value="{{ $district }}" @selected($selectedDistrict === $district)>{{ $district }}</option>
            @endforeach
        </select>
        @error('district')<p id="village-district-error" role="alert">{{ $message }}</p>@enderror
    </div>
    <x-admin.form-field name="name" label="Village name" :value="$village->name ?? null" maxlength="255" required />
    <div class="actions"><button class="button" type="submit">{{ isset($village) ? 'Save changes' : 'Add village' }}</button><a class="button secondary" href="{{ route('admin.villages.index') }}">Cancel</a></div>
</form></div>
<style>.admin-form-field select{width:100%;padding:10px 12px;border:1px solid #bbcbbb;border-radius:8px;background:#fff;color:#24382f;font:inherit}.admin-form-field select[aria-invalid=true]{border-color:#a53d35}.admin-form-field p{margin:0;color:#a53d35;font-size:.85rem}</style>
<script>
    const districtsByState = {{ Js::from($geography) }};
    const stateSelect = document.getElementById('village-state');
    const districtSelect = document.getElementById('village-district');
    stateSelect.addEventListener('change', () => {
        districtSelect.replaceChildren(new Option('Choose a district', ''));
        for (const district of districtsByState[stateSelect.value] ?? []) {
            districtSelect.add(new Option(district, district));
        }
        districtSelect.disabled = !stateSelect.value;
    });
    districtSelect.disabled = !stateSelect.value;
</script>
@endsection

