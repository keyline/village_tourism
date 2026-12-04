<!doctype html>
<html lang="en">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
    <title>{{ config('app.name') }}</title>
    <x-brand-head />
    @vite(['resources/css/app.css', 'resources/js/app.jsx'])
</head>
<body><div id="app"></div></body>
</html>
