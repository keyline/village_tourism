@props(['record', 'module'])
@php
    $location = $record->villages->first();
    $state = $location?->state ?? ($module === 'accommodations' ? $record->taluka?->state?->name : null);
    $district = $location?->district ?? ($module === 'accommodations' ? $record->taluka?->district?->name : null);
    $region = match (strtolower($state ?? '')) {
        'odisha' => 'odisha',
        'jharkhand' => 'jharkhand',
        default => 'neutral',
    };
    $label = \App\Services\ContentModules::LABELS[$module];
    $address = collect([$location?->name, $district, $state])->filter()->unique()->join(', ');
    $types = match ($module) {
        'tours', 'attractions', 'events' => $record->types ?? [],
        'accommodations' => $record->accommodationType ? [$record->accommodationType->name] : [],
        default => $record->offeringTypes->pluck('name')->all(),
    };
    $photo = $record->photos->first();
    $thumbnail = $photo ? route('admin.'.$module.'.photos.show', [$record, $photo, 'thumbnail']) : null;
    $original = $photo ? route('admin.'.$module.'.photos.show', [$record, $photo, 'original']) : null;
@endphp
<details class="app-listing-preview">
    <summary>App preview · {{ $state ?: 'State not assigned' }}</summary>
    <section class="admin-card" aria-label="Listing app preview">
        <p class="muted">Preview of the saved content. Titles show up to two lines on cards; addresses show one line. Phone width and text settings can affect wrapping. Publication still depends on approval.</p>
        <div class="app-preview-columns">
            <div><h3>Home card</h3>
                <div class="app-state-preview app-card-preview app-card-preview--{{ $module }}" data-region="{{ $region }}">
                    <x-admin.app-preview-photo :module="$module" :label="$label" :source="$thumbnail" :name="$record->name" tag />
                    <div class="app-card-copy"><strong class="app-card-title" title="{{ $record->name }}">{{ $record->name }}</strong><span class="app-card-address" title="{{ $address }}">{{ $address ?: 'Location not assigned' }}</span><small class="app-card-types">{{ implode(' · ', $types) }}</small></div>
                </div>
            </div>
            <div><h3>Details page</h3>
                <div class="app-state-preview app-preview-frame" data-region="{{ $region }}">
                    <x-admin.app-preview-header :state="$state ?? ''" :title="$record->name" />
                    <div class="app-preview-paper app-detail-preview">
                        <x-admin.app-preview-photo :module="$module" :label="$label" :source="$original" :name="$record->name" />
                        <small>{{ $label }}</small><h4>{{ $record->name }}</h4><span class="app-card-address" title="{{ $address }}">{{ $address ?: 'Location not assigned' }}</span>
                        <div class="app-preview-types">@foreach ($types as $type)<span>{{ $type }}</span>@endforeach</div>
                        <x-admin.listing-description :value="$record->description" />
                    </div>
                </div>
            </div>
        </div>
    </section>
</details>
