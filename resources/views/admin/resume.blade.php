<!doctype html>
<html lang="en">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Continuing sign in | Village Tourism</title>
</head>
<body>
    <main>
        <p>Continuing your secure session…</p>
        <form id="refresh-form" method="post" action="{{ route('admin.refresh') }}">
            @csrf
            <button type="submit">Continue</button>
        </form>
    </main>
    <script>document.getElementById('refresh-form').submit();</script>
</body>
</html>
