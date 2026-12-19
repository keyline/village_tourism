<meta name="application-name" content="{{ config('app.name') }}">
<meta name="description" content="{{ config('app.subtitle') }}. {{ config('app.tagline') }}">
<meta name="theme-color" content="#92411A">
<link rel="icon" type="image/x-icon" sizes="16x16 32x32 48x48 64x64 256x256" href="{{ asset('favicon.ico') }}?v={{ filemtime(public_path('favicon.ico')) }}">
<link rel="icon" type="image/svg+xml" sizes="any" href="{{ asset('images/admin/setu-icon.svg') }}?v={{ filemtime(public_path('images/admin/setu-icon.svg')) }}">
<link rel="apple-touch-icon" sizes="180x180" href="{{ asset('apple-touch-icon.png') }}?v={{ filemtime(public_path('apple-touch-icon.png')) }}">
<link rel="preload" href="{{ asset('fonts/manrope/Manrope-Regular.ttf') }}" as="font" type="font/ttf" crossorigin>
<link rel="preload" href="{{ asset('fonts/manrope/Manrope-Bold.ttf') }}" as="font" type="font/ttf" crossorigin>
<link rel="stylesheet" href="{{ asset('typography.css') }}">
<link rel="stylesheet" href="{{ asset('branding.css') }}">
<link rel="stylesheet" href="{{ asset('admin-components.css') }}">
