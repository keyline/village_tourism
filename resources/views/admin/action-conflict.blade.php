<x-auth-layout title="Action could not be completed">
    <div class="auth-heading">
        <h1>Action could not be completed</h1>
        <p role="alert">{{ $message }}</p>
    </div>
    <div class="auth-form">
        <a class="auth-button" href="{{ $detailsUrl }}">Return to details</a>
        <a href="{{ $editUrl }}">Edit listing</a>
    </div>
</x-auth-layout>
