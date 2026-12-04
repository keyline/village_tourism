<x-auth-layout title="Continuing sign in">
    <div class="auth-heading">
        <h1>Continuing sign in</h1>
        <p>Continuing your secure session&hellip;</p>
    </div>
    <form class="auth-form" id="refresh-form" method="post" action="{{ route('admin.refresh') }}">
        @csrf
        <button class="auth-button" type="submit">Continue</button>
    </form>
    <script>document.getElementById('refresh-form').submit();</script>
</x-auth-layout>
