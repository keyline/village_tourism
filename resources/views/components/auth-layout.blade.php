@props(['title'])
<!doctype html>
<html lang="en">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>{{ $title }} | {{ config('app.name') }}</title>
    <x-brand-head />
    <link rel="stylesheet" href="{{ asset('auth.css') }}">
<x-admin.theme-head />
</head>
<body class="auth-page admin-ui">
    <main class="auth-card">
        <x-brand />
        <div class="auth-content">{{ $slot }}</div>
    </main>
</body>
</html>
