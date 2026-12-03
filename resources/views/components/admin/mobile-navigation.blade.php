@props(['active' => 'dashboard'])

<details class="mobile-nav">
    <summary aria-label="Open navigation"><svg class="icon" aria-hidden="true"><use href="#i-menu"/></svg></summary>
    <nav class="mobile-menu nav-list" aria-label="Mobile admin sections">
        <x-admin.navigation :active="$active" />
    </nav>
</details>
