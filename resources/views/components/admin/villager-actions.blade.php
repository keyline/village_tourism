@props(['registration', 'showView' => true])
<div {{ $attributes->class(['row-actions', 'villager-actions']) }}>
    @if ($showView)
        <a class="row-action" href="{{ route('admin.villagers.show', $registration) }}">{{ $registration->approval_status === 'pending' ? 'Review' : 'View' }}</a>
    @endif
    <a class="row-action" href="{{ route('admin.villagers.edit', $registration) }}" aria-label="Edit {{ $registration->user->name }}"><svg class="icon" aria-hidden="true"><use href="#i-edit"/></svg>Edit</a>
    @if ($registration->user->is_active)
        <x-admin.confirm-dialog :action="route('admin.villagers.disable', $registration)" title="Disable enterprise?" :message="'Disable '.$registration->user->name.'? Their app sessions will end. You can enable the account again later.'" confirm-label="Disable">
            <input type="hidden" name="submission_version" value="{{ $registration->submission_version }}">
            <x-slot:trigger><button class="row-action row-action--disable" type="button" aria-label="Disable {{ $registration->user->name }}"><svg class="icon" aria-hidden="true"><use href="#i-disable"/></svg>Disable</button></x-slot:trigger>
        </x-admin.confirm-dialog>
    @else
        <x-admin.confirm-dialog :action="route('admin.villagers.enable', $registration)" title="Enable enterprise?" :message="'Enable '.$registration->user->name.'? They can sign in again. The application approval status stays unchanged.'" confirm-label="Enable">
            <input type="hidden" name="submission_version" value="{{ $registration->submission_version }}">
            <x-slot:trigger><button class="row-action row-action--enable" type="button" aria-label="Enable {{ $registration->user->name }}"><svg class="icon" aria-hidden="true"><use href="#i-enable"/></svg>Enable</button></x-slot:trigger>
        </x-admin.confirm-dialog>
    @endif
    <x-admin.confirm-dialog :action="route('admin.villagers.destroy', $registration)" method="DELETE" title="Remove enterprise?" :message="'Remove '.$registration->user->name.' from the enterprise list and end their app access? Their registration and review history will be retained. This action cannot be undone from this page.'" confirm-label="Remove">
        <input type="hidden" name="submission_version" value="{{ $registration->submission_version }}">
        <x-slot:trigger><button class="row-action row-action--remove" type="button" aria-label="Remove {{ $registration->user->name }}"><svg class="icon" aria-hidden="true"><use href="#i-trash"/></svg>Remove</button></x-slot:trigger>
    </x-admin.confirm-dialog>
</div>
