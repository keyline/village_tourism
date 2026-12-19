@props(['id', 'name', 'label', 'value' => null, 'maxWords' => null, 'maxlength', 'rows' => 4, 'required' => false, 'richText' => false])
@php
    $currentValue = old($name, $value ?? '');
    $currentValue = is_string($currentValue) ? $currentValue : '';
@endphp
<div class="admin-form-field admin-form-full">
    <label for="{{ $id }}">{{ $label }}</label>
    <textarea id="{{ $id }}" name="{{ $name }}" rows="{{ $rows }}" @if ($maxWords !== null) maxlength="{{ $maxlength }}" data-max-words="{{ $maxWords }}" @endif data-max-characters="{{ $maxlength }}" data-word-label="{{ $label }}" data-rich-text="{{ $richText ? 'true' : 'false' }}" @required($required && ! $richText) aria-required="{{ $required ? 'true' : 'false' }}" aria-invalid="{{ $errors->has($name) ? 'true' : 'false' }}" aria-describedby="{{ $id }}-count{{ $errors->has($name) ? ' '.$id.'-error' : '' }}">{{ $currentValue }}</textarea>
    <small id="{{ $id }}-count" data-word-count>@if ($maxWords !== null){{ \App\Rules\MaxWords::count($currentValue, $richText) }} / {{ $maxWords }} words (maximum {{ number_format($maxlength) }} characters).@else{{ mb_strlen(trim($currentValue)) }} / {{ $maxlength }} characters (including spaces).@endif</small>
    @error($name)<p id="{{ $id }}-error" role="alert">{{ $message }}</p>@enderror
</div>
@once
    <script src="{{ asset('admin-word-limits.js') }}?v={{ filemtime(public_path('admin-word-limits.js')) }}" defer></script>
@endonce

@if ($richText)
    @once
        @vite('resources/js/local-business-editor.js')
    @endonce
@endif
