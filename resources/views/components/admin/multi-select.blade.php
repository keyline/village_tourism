@props(['name', 'label', 'options', 'selected' => [], 'placeholder' => 'Select items', 'showInactive' => false, 'stateSelectId' => null, 'districtSelectId' => null, 'villageSelectName' => null, 'eventSelectId' => null, 'createName' => null, 'createValue' => null, 'createMaxlength' => 150, 'includeCoordinates' => false])
@php($selectedIds = array_map('strval', $selected))
<div class="admin-form-field">
    <span class="admin-multi-select-label">{{ $label }}</span>
    <details class="admin-multi-select" data-multi-select @if ($stateSelectId) data-state-select="{{ $stateSelectId }}" @endif @if ($districtSelectId) data-district-select="{{ $districtSelectId }}" @endif @if ($villageSelectName) data-village-select="{{ $villageSelectName }}" @endif @if ($eventSelectId) data-event-select="{{ $eventSelectId }}" @endif>
        <summary aria-label="{{ $label }}: choose multiple" aria-expanded="false">
            <span class="admin-multi-select-tags" data-selected-tags>
                @foreach ($options as $option)
                    @if (in_array((string) $option->id, $selectedIds, true))
                        <span class="admin-multi-select-tag">{{ $option->name }}{{ $showInactive && ($option->status ?? null) !== 'active' ? ' (Inactive)' : '' }}</span>
                    @endif
                @endforeach
            </span>
            <span class="admin-multi-select-placeholder" data-placeholder @if (count($selectedIds) > 0) hidden @endif>{{ $placeholder }}</span>
            <svg class="admin-multi-select-chevron" viewBox="0 0 20 20" fill="none" aria-hidden="true"><path d="m5 7.5 5 5 5-5" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"/></svg>
        </summary>
        <div class="admin-multi-select-panel">
            <input type="search" class="admin-multi-select-search" placeholder="Search {{ strtolower($label) }}" aria-label="Search {{ strtolower($label) }}" data-option-search>
            @if ($createName)<button class="admin-multi-select-add" type="button" data-add-option hidden></button>@endif
            <div class="admin-multi-select-toolbar"><span data-selection-count>0 selected</span><button type="button" data-clear-selection>Clear all</button></div>
            <div class="admin-multi-select-options">
                @forelse ($options as $option)
                    <label class="admin-multi-select-option" data-option @if ($stateSelectId) data-state-id="{{ $option->state_id ?? '' }}" @endif @if ($districtSelectId) data-district-id="{{ $option->district_id ?? '' }}" @endif @if ($villageSelectName || $eventSelectId) data-village-ids="{{ implode(',', $option->village_ids) }}" @endif @if ($includeCoordinates) data-latitude="{{ $option->latitude }}" data-longitude="{{ $option->longitude }}" @endif>
                        <input type="checkbox" name="{{ $name }}[]" value="{{ $option->id }}" @checked(in_array((string) $option->id, $selectedIds, true))>
                        <span>{{ $option->name }}{{ $showInactive && ($option->status ?? null) !== 'active' ? ' (Inactive)' : '' }}</span>
                    </label>
                @empty
                    <div class="admin-multi-select-empty">No active options available.</div>
                @endforelse
                <div class="admin-multi-select-empty" data-no-matches hidden>No matches found.</div>
            </div>
        </div>
    </details>
    @if ($createName)
        <input type="hidden" name="{{ $createName }}" value="{{ $createValue }}" data-created-option data-max-length="{{ $createMaxlength }}">
        @error($createName)<p role="alert">{{ $message }}</p>@enderror
    @endif
    @error($name)<p role="alert">{{ $message }}</p>@enderror
    @error($name.'.*')<p role="alert">{{ $message }}</p>@enderror
</div>
@once
<script>
document.addEventListener('DOMContentLoaded', () => {
    document.querySelectorAll('[data-multi-select]').forEach(select => {
        const summary = select.querySelector('summary');
        const tags = select.querySelector('[data-selected-tags]');
        const placeholder = select.querySelector('[data-placeholder]');
        const search = select.querySelector('[data-option-search]');
        const count = select.querySelector('[data-selection-count]');
        const created = select.parentElement.querySelector('[data-created-option]');
        const add = select.querySelector('[data-add-option]');
        const options = [...select.querySelectorAll('[data-option]')];
        const setChecked = (checkbox, checked) => {
            if (checkbox.checked === checked) return;
            checkbox.checked = checked;
            checkbox.dispatchEvent(new Event('change', { bubbles: true }));
        };
        const state = select.dataset.stateSelect ? document.getElementById(select.dataset.stateSelect) : null;
        const district = select.dataset.districtSelect ? document.getElementById(select.dataset.districtSelect) : null;
        const villageSelect = select.dataset.villageSelect;
        const eventSelect = select.dataset.eventSelect ? document.getElementById(select.dataset.eventSelect) : null;
        const selectedVillages = () => [...select.closest('form').querySelectorAll('input[name="' + villageSelect + '[]"]:checked')].map(input => input.value);
        const eventVillages = () => eventSelect?.selectedOptions[0]?.dataset.villageIds?.split(',').filter(Boolean) ?? [];
        const render = () => {
            tags.replaceChildren();
            options.filter(option => option.querySelector('input').checked).forEach(option => {
                const chip = document.createElement('span');
                chip.className = 'admin-multi-select-tag';
                const text = document.createElement('span');
                text.textContent = option.querySelector('span').textContent;
                const remove = document.createElement('button');
                remove.type = 'button';
                remove.setAttribute('aria-label', 'Remove ' + text.textContent);
                remove.textContent = '×';
                remove.addEventListener('click', event => {
                    event.preventDefault();
                    event.stopPropagation();
                    setChecked(option.querySelector('input'), false);
                });
                chip.append(text, remove);
                tags.append(chip);
            });
            if (created?.value.trim()) {
                const chip = document.createElement('span');
                chip.className = 'admin-multi-select-tag';
                const name = document.createElement('span');
                name.textContent = created.value.trim();
                const remove = document.createElement('button');
                remove.type = 'button';
                remove.setAttribute('aria-label', 'Remove ' + name.textContent);
                remove.textContent = '×';
                remove.addEventListener('click', event => {
                    event.preventDefault();
                    event.stopPropagation();
                    created.value = '';
                    filter();
                });
                chip.append(name, remove);
                tags.append(chip);
            }
            placeholder.hidden = tags.childElementCount > 0;
            count.textContent = tags.childElementCount + ' selected';
        };
        const filter = () => {
            const query = search.value.trim().toLocaleLowerCase();
            let visible = 0;
            options.forEach(option => {
                const wrongState = state && option.dataset.stateId !== state.value;
                const wrongDistrict = district && option.dataset.districtId !== district.value;
                const wrongVillage = villageSelect && !option.dataset.villageIds.split(',').some(id => selectedVillages().includes(id));
                const wrongEvent = eventSelect && !option.dataset.villageIds.split(',').some(id => eventVillages().includes(id));
                const inactive = Boolean(select.closest('[hidden]'));
                const checkbox = option.querySelector('input');
                if (wrongState || wrongDistrict || wrongVillage || wrongEvent) setChecked(checkbox, false);
                checkbox.disabled = Boolean(inactive || wrongState || wrongDistrict || wrongVillage || wrongEvent);
                option.hidden = !option.textContent.toLocaleLowerCase().includes(query) || wrongState || wrongDistrict || wrongVillage || wrongEvent;
                if (!option.hidden) visible++;
            });
            if (add) {
                const value = search.value.trim();
                const exists = options.some(option => option.querySelector('span').textContent.trim().toLocaleLowerCase() === query);
                add.hidden = !value || value.length > Number(created.dataset.maxLength) || exists || created.value.trim().toLocaleLowerCase() === query;
                add.textContent = 'Add "' + value + '"';
            }
            select.querySelector('[data-no-matches]').hidden = visible > 0;
            render();
        };
        select.addEventListener('toggle', () => {
            if (state && !state.value) select.open = false;
            if (district && !district.value) select.open = false;
            if (villageSelect && selectedVillages().length === 0) select.open = false;
            if (eventSelect && eventVillages().length === 0) select.open = false;
            summary.setAttribute('aria-expanded', select.open ? 'true' : 'false');
            if (select.open) search.focus();
        });
        select.addEventListener('change', render);
        select.addEventListener('refresh', filter);
        select.querySelector('[data-clear-selection]').addEventListener('click', () => {
            options.forEach(option => setChecked(option.querySelector('input'), false));
            if (created) created.value = '';
            filter();
            search.focus();
        });
        if (add) add.addEventListener('click', () => {
            if (add.hidden) return;
            created.value = search.value.trim();
            search.value = '';
            filter();
            select.open = false;
            summary.focus();
        });
        search.addEventListener('input', filter);
        if (state) {
            summary.addEventListener('click', event => { if (!state.value) event.preventDefault(); });
            state.addEventListener('change', () => { select.open = false; filter(); });
            summary.setAttribute('aria-disabled', state.value ? 'false' : 'true');
            state.addEventListener('change', () => summary.setAttribute('aria-disabled', state.value ? 'false' : 'true'));
            select.closest('form').addEventListener('submit', filter);
        }
        if (district) {
            summary.addEventListener('click', event => { if (!district.value) event.preventDefault(); });
            district.addEventListener('change', () => {
                select.open = false;
                filter();
            });
            summary.setAttribute('aria-disabled', district.value ? 'false' : 'true');
            district.addEventListener('change', () => summary.setAttribute('aria-disabled', district.value ? 'false' : 'true'));
            select.closest('form').addEventListener('submit', filter);
        }
        if (villageSelect) {
            summary.addEventListener('click', event => { if (selectedVillages().length === 0) event.preventDefault(); });
            select.closest('form').addEventListener('change', event => {
                if (event.target.matches('input[name="' + villageSelect + '[]"]')) {
                    select.open = false;
                    filter();
                }
            });
            select.closest('form').addEventListener('submit', filter);
        }
        if (eventSelect) {
            summary.addEventListener('click', event => { if (eventVillages().length === 0) event.preventDefault(); });
            eventSelect.addEventListener('change', () => { select.open = false; filter(); });
            select.closest('form').addEventListener('submit', filter);
        }
        search.addEventListener('keydown', event => {
            if (event.key === 'Escape') { select.open = false; summary.focus(); }
        });
        filter();
        render();
    });
    document.addEventListener('click', event => {
        document.querySelectorAll('[data-multi-select][open]').forEach(select => {
            if (!select.contains(event.target)) select.open = false;
        });
    });
});
</script>
@endonce
