@props(['action', 'title' => 'Confirm action', 'message' => 'Are you sure you want to continue?', 'confirmLabel' => 'Confirm', 'method' => 'POST'])
@php($dialogId = 'admin-confirm-'.Str::random(12))
<span {{ $attributes->class(['admin-confirm-trigger']) }} data-confirm-target="{{ $dialogId }}">{{ $trigger }}</span>
<dialog id="{{ $dialogId }}" class="admin-confirm-dialog" aria-labelledby="{{ $dialogId }}-title" aria-describedby="{{ $dialogId }}-message">
<h2 id="{{ $dialogId }}-title">{{ $title }}</h2><p id="{{ $dialogId }}-message">{{ $message }}</p>
<div class="admin-confirm-actions"><form method="dialog"><button type="submit">Cancel</button></form>
<form method="post" action="{{ $action }}">@csrf @if (strtoupper($method) !== 'POST') @method($method) @endif<button type="submit" class="admin-confirm-submit">{{ $confirmLabel }}</button></form></div>
</dialog>
@once<style>.admin-confirm-dialog{max-width:min(420px,calc(100vw - 32px));border:0;border-radius:14px;padding:24px;box-shadow:0 20px 60px #17312240;color:#263d2e}.admin-confirm-dialog::backdrop{background:#10221699}.admin-confirm-dialog h2{margin:0 0 10px;font-size:1.2rem}.admin-confirm-dialog p{line-height:1.5}.admin-confirm-actions{display:flex;justify-content:flex-end;gap:10px;margin-top:20px}.admin-confirm-actions button{padding:9px 14px;border:1px solid #cdd9cc;border-radius:8px;background:#fff;cursor:pointer}.admin-confirm-actions .admin-confirm-submit{background:#285b3c;color:#fff;border-color:#285b3c}</style>
<script>document.addEventListener('click',function(event){const trigger=event.target.closest('[data-confirm-target]');if(!trigger)return;const dialog=document.getElementById(trigger.dataset.confirmTarget);if(dialog&&event.target.closest('button, a')){event.preventDefault();dialog.showModal();}});</script>@endonce
