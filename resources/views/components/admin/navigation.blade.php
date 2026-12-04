@props(['active' => 'dashboard'])

<a class="nav-item {{ $active === 'dashboard' ? 'active' : '' }}" href="{{ route('home') }}" @if ($active === 'dashboard') aria-current="page" @endif><svg class="icon" aria-hidden="true"><use href="#i-grid"/></svg>Dashboard</a>
<a class="nav-item {{ $active === 'villages' ? 'active' : '' }}" href="{{ route('admin.villages.index') }}" @if ($active === 'villages') aria-current="page" @endif><svg class="icon" aria-hidden="true"><use href="#i-map"/></svg>Villages</a>
<a class="nav-item {{ $active === 'categories' ? 'active' : '' }}" href="{{ route('admin.categories.index') }}" @if ($active === 'categories') aria-current="page" @endif><svg class="icon" aria-hidden="true"><use href="#i-layers"/></svg>Categories</a>
<a class="nav-item {{ $active === 'villagers' ? 'active' : '' }}" href="{{ route('admin.villagers.pending') }}" @if ($active === 'villagers') aria-current="page" @endif><svg class="icon" aria-hidden="true"><use href="#i-users"/></svg>Villagers
    @if ($pendingVillagerNavigationCount > 0)
        <span class="nav-count" aria-label="{{ $pendingVillagerNavigationCount }} pending villager {{ $pendingVillagerNavigationCount === 1 ? 'request' : 'requests' }}">{{ $pendingVillagerNavigationCount }}</span>
    @endif
</a>
<span class="nav-item"><svg class="icon" aria-hidden="true"><use href="#i-list"/></svg>Listings<span class="tag">Soon</span></span>
<span class="nav-item"><svg class="icon" aria-hidden="true"><use href="#i-megaphone"/></svg>Announcements<span class="tag">Soon</span></span>
<span class="nav-item"><svg class="icon" aria-hidden="true"><use href="#i-chart"/></svg>Reports<span class="tag">Soon</span></span>
