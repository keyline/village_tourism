<div class="row-actions">
    <a class="row-action" href="{{ route('admin.categories.edit', $category) }}" aria-label="Edit {{ $category->name }}">
        <svg class="icon" aria-hidden="true"><use href="#i-edit"/></svg>Edit
    </a>
    @if ($category->status === 'active')
        <x-admin.confirm-dialog :action="route('admin.categories.disable', $category)" title="Disable category?" :message="'Disable '.$category->name.'? It will be hidden from new listing choices. You can enable it again later.'" confirm-label="Disable">
            <x-slot:trigger>
                <button class="row-action row-action--disable" type="button" aria-label="Disable {{ $category->name }}">
                    <svg class="icon" aria-hidden="true"><use href="#i-disable"/></svg>Disable
                </button>
            </x-slot:trigger>
        </x-admin.confirm-dialog>
    @else
        <x-admin.confirm-dialog :action="route('admin.categories.enable', $category)" title="Enable category?" :message="'Enable '.$category->name.'? It will be available for new listings again.'" confirm-label="Enable">
            <x-slot:trigger>
                <button class="row-action row-action--enable" type="button" aria-label="Enable {{ $category->name }}">
                    <svg class="icon" aria-hidden="true"><use href="#i-enable"/></svg>Enable
                </button>
            </x-slot:trigger>
        </x-admin.confirm-dialog>
    @endif
    <x-admin.confirm-dialog :action="route('admin.categories.destroy', $category)" method="DELETE" title="Remove category?" :message="'Remove '.$category->name.' from category management and new listing choices? Existing listings will keep their category information. Use Disable if you may need this category again.'" confirm-label="Remove">
        <x-slot:trigger>
            <button class="row-action row-action--remove" type="button" aria-label="Remove {{ $category->name }}">
                <svg class="icon" aria-hidden="true"><use href="#i-trash"/></svg>Remove
            </button>
        </x-slot:trigger>
    </x-admin.confirm-dialog>
</div>
