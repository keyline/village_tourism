@props(['name', 'label', 'type' => 'text', 'value' => null, 'required' => false])
@php($fieldId = $attributes->get('id', 'field-'.str_replace(['[', ']', '.'], '-', $name)))
<div class="admin-form-field"><label for="{{ $fieldId }}">{{ $label }}</label>
<input {{ $attributes->except('id')->merge(['id' => $fieldId, 'name' => $name, 'type' => $type, 'value' => $type === 'password' ? null : old($name, $value), 'required' => $required, 'aria-invalid' => $errors->has($name) ? 'true' : 'false', 'aria-describedby' => $errors->has($name) ? $fieldId.'-error' : null]) }}>
@error($name)<p id="{{ $fieldId }}-error" role="alert">{{ $message }}</p>@enderror</div>
@once<style>.admin-form-field{display:grid;gap:6px}.admin-form-field label{font-weight:700;color:#365342}.admin-form-field input{width:100%;box-sizing:border-box;min-height:42px;padding:8px 11px;font-size:13px;border:1px solid #bbcbbb;border-radius:8px}.admin-form-field input[aria-invalid=true]{border-color:#a53d35}.admin-form-field p{margin:0;color:#a53d35;font-size:.85rem}</style>@endonce
