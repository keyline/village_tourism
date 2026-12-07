@extends('admin.layout')
@section('title', 'New announcement')
@section('section-key', 'announcements')
@section('section-title', 'Announcements')
@section('content')
<x-admin.page-heading>
    <p class="eyebrow">Announcements</p><h1>New announcement</h1><p class="muted">Compose a message for villagers. Sending will be added in a later step.</p>
</x-admin.page-heading>
<div class="announcement-layout">
    <div class="admin-card admin-card--compact">
        <div class="announcement-form" role="group" aria-label="Announcement draft">
            <label for="announcement-title">Title <span aria-hidden="true">*</span></label>
            <input id="announcement-title" name="title" type="text" maxlength="150" placeholder="Announcement title" autocomplete="off" required>
            <label for="announcement-message">Message <span aria-hidden="true">*</span></label>
            <textarea id="announcement-message" name="message" rows="5" maxlength="5000" placeholder="Write the announcement message" required></textarea>
            <fieldset class="recipient-fieldset">
                <legend>Intended recipients</legend>
                <label class="recipient-choice"><input type="radio" name="recipients" value="approved_active_villagers" checked> All approved, active villagers</label>
                <p class="muted">Pending, rejected, and deactivated villagers are excluded.</p>
            </fieldset>
            <div class="actions"><button class="button" type="button" disabled aria-describedby="send-unavailable">Send announcement</button><span id="send-unavailable" class="muted">Sending is unavailable in this UI preview.</span></div>
        </div>
    </div>
    <aside class="admin-card announcement-guidance" aria-label="Recipient rule"><h2>Recipient rule</h2><p>When sending is implemented, this announcement is intended for villagers with approved registrations and active accounts.</p><p>Recipients will be determined when the announcement is sent. This preview does not save a draft or notify anyone.</p></aside>
</div>
<style>.announcement-layout{display:grid;grid-template-columns:minmax(0,1.6fr) minmax(240px,.7fr);gap:18px;align-items:start}.announcement-form{display:grid;gap:10px}.announcement-form>label,.recipient-fieldset legend{color:#365342;font-weight:700}.announcement-form input[type=text],.announcement-form textarea{width:100%;padding:11px 12px;border:1px solid #bbcbbb;border-radius:8px;background:#fff;color:#24382f;font:inherit}.announcement-form textarea{resize:vertical}.recipient-fieldset{margin:10px 0 12px;padding:17px;border:1px solid #dce6db;border-radius:10px}.recipient-fieldset legend{padding:0 5px}.recipient-choice{display:flex;align-items:center;gap:9px;font-weight:600}.recipient-fieldset p{margin:9px 0 0 24px;font-size:.85rem}.announcement-form button:disabled{opacity:.55;cursor:not-allowed}.announcement-guidance h2{margin:0 0 12px;font-size:17px;color:#1c3b2b}.announcement-guidance p{color:#647368;line-height:1.6}.announcement-guidance p:last-child{margin-bottom:0}@media(max-width:850px){.announcement-layout{grid-template-columns:1fr}}</style>
@endsection
