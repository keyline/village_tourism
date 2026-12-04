@props(['name', 'label', 'type' => 'text', 'value' => null, 'required' => false])
@php($fieldId = $attributes->get('id', 'field-'.str_replace(['[', ']', '.'], '-', $name)))
<div class="admin-form-field"><label for="{{ $fieldId }}">{{ $label }}</label>
<input {{ $attributes->except('id')->merge(['id' => $fieldId, 'name' => $name, 'type' => $type, 'value' => $type === 'password' ? null : old($name, $value), 'required' => $required, 'aria-invalid' => $errors->has($name) ? 'true' : 'false', 'aria-describedby' => $errors->has($name) ? $fieldId.'-error' : null]) }}>
@error($name)<p id="{{ $fieldId }}-error" role="alert">{{ $message }}</p>@enderror</div>
