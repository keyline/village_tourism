@props(['module', 'label', 'source' => null, 'name', 'tag' => false])
<div class="app-preview-photo">
    <img class="app-preview-category" src="{{ asset('images/admin/xd-jharkhand-'.$module.'.svg') }}" width="58" height="58" alt="{{ $label }} category artwork">
    @if ($source)<img src="{{ $source }}" alt="{{ $name }}" loading="lazy" data-preview-photo>@endif
    @if ($tag)<span class="app-image-tag">{{ $label }}</span>@endif
</div>
