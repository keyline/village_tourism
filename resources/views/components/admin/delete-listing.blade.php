@props(['module', 'record'])
<x-admin.confirm-dialog
    :action="route('admin.content.destroy', ['module' => $module, 'content' => $record->id])"
    title="Delete listing?"
    :message="'Delete '.$record->name.'? It will be hidden from active listings. Its data, photos and existing enquiries will be kept.'"
    confirm-label="Delete"
    method="DELETE"
>
    <input type="hidden" name="version" value="{{ $record->version }}">
    <x-slot:trigger><button class="button danger" type="button" aria-label="Delete {{ $record->name }}">Delete</button></x-slot:trigger>
</x-admin.confirm-dialog>
