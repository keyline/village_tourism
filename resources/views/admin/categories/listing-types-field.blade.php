@php
    $selectedTypes = old('listing_types', $category->listing_types ?? []);
    $selectedTypes = is_array($selectedTypes) ? $selectedTypes : [];
    $typeError = $errors->first('listing_types') ?: $errors->first('listing_types.*');
@endphp
<fieldset class="category-types" aria-describedby="listing-types-hint{{ $typeError ? ' listing-types-error' : '' }}" aria-invalid="{{ $typeError ? 'true' : 'false' }}">
    <legend>Listing types</legend>
    <p id="listing-types-hint" class="muted">Choose at least one. This category will appear for the selected types.</p>
    <div class="category-type-options">
        @foreach ($listingTypes as $type => $label)
            <label class="category-type-option" for="listing-type-{{ $type }}">
                <input id="listing-type-{{ $type }}" type="checkbox" name="listing_types[]" value="{{ $type }}" @checked(in_array($type, $selectedTypes, true))>
                <span>{{ $label }}</span>
            </label>
        @endforeach
    </div>
    @if ($typeError)<p id="listing-types-error" class="category-types-error" role="alert">{{ $typeError }}</p>@endif
</fieldset>
