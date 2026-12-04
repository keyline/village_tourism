@props(['action', 'title' => 'Confirm action', 'message' => 'Are you sure you want to continue?', 'confirmLabel' => 'Confirm', 'method' => 'POST'])
@php($dialogId = 'admin-confirm-'.Str::random(12))
<span {{ $attributes->class(['admin-confirm-trigger']) }} data-confirm-target="{{ $dialogId }}">{{ $trigger }}</span>
<dialog id="{{ $dialogId }}" class="admin-confirm-dialog" aria-labelledby="{{ $dialogId }}-title" aria-describedby="{{ $dialogId }}-message">
<h2 id="{{ $dialogId }}-title">{{ $title }}</h2><p id="{{ $dialogId }}-message">{{ $message }}</p>
<div class="admin-confirm-actions"><form method="dialog"><button type="submit">Cancel</button></form>
<form method="post" action="{{ $action }}">@csrf @if (strtoupper($method) !== 'POST') @method($method) @endif{{ $slot }}<button type="submit" class="admin-confirm-submit">{{ $confirmLabel }}</button></form></div>
</dialog>
@once
<script>document.addEventListener('click',function(event){const trigger=event.target.closest('[data-confirm-target]');if(!trigger)return;const dialog=document.getElementById(trigger.dataset.confirmTarget);if(dialog&&event.target.closest('button, a')){event.preventDefault();dialog.showModal();}});</script>@endonce
