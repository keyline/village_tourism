@props(['compact' => false])

<a href="{{ route('home', [], false) }}" {{ $attributes->merge(['class' => 'setu-brand']) }}>
    <img class="setu-brand__icon" src="{{ asset('images/admin/setu-icon.svg') }}" width="40" height="40" alt="">
    <span class="setu-brand__copy">
        <span class="setu-brand__name">{{ config('app.name') }}</span>
        @unless ($compact)
            <span class="setu-brand__subtitle">{{ config('app.subtitle') }}</span>
            <span class="setu-brand__tagline">{{ config('app.tagline') }}</span>
        @endunless
    </span>
</a>
