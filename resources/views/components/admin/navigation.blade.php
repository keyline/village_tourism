@props(['active' => 'dashboard'])

<a class="nav-item {{ $active === 'dashboard' ? 'active' : '' }}" href="{{ route('home') }}" @if ($active === 'dashboard') aria-current="page" @endif><svg class="icon" aria-hidden="true"><use href="#i-grid"/></svg>Dashboard</a>
@php($masterSections = ['villages', 'states', 'districts', 'talukas', 'categories', 'accommodation-types', 'offering-types', 'tour-types', 'attraction-types', 'event-types', 'product-categories', 'communities', 'airports', 'headquarters', 'rail-stations'])
<details class="master-menu" @if (in_array($active, $masterSections, true)) open @endif>
    <summary class="nav-item master-menu-trigger {{ in_array($active, $masterSections, true) ? 'active' : '' }}"><svg class="icon" aria-hidden="true"><use href="#i-layers"/></svg><span>Master</span><svg class="icon master-menu-chevron" aria-hidden="true" viewBox="0 0 24 24"><path d="m6 9 6 6 6-6"/></svg></summary>
    <div class="master-menu-links">
<a class="nav-item {{ $active === 'villages' ? 'active' : '' }}" href="{{ route('admin.villages.index') }}" @if ($active === 'villages') aria-current="page" @endif><svg class="icon" aria-hidden="true"><use href="#i-map"/></svg>Village Master</a>
<a class="nav-item {{ $active === 'states' ? 'active' : '' }}" href="{{ route('admin.states.index') }}" @if ($active === 'states') aria-current="page" @endif><svg class="icon" aria-hidden="true"><use href="#i-map"/></svg>State Master</a>
<a class="nav-item {{ $active === 'districts' ? 'active' : '' }}" href="{{ route('admin.districts.index') }}" @if ($active === 'districts') aria-current="page" @endif><svg class="icon" aria-hidden="true"><use href="#i-map"/></svg>District Master</a>
<a class="nav-item {{ $active === 'talukas' ? 'active' : '' }}" href="{{ route('admin.talukas.index') }}" @if ($active === 'talukas') aria-current="page" @endif><svg class="icon" aria-hidden="true"><use href="#i-map"/></svg>Taluka Master</a>
<a class="nav-item {{ $active === 'categories' ? 'active' : '' }}" href="{{ route('admin.categories.index') }}" @if ($active === 'categories') aria-current="page" @endif><svg class="icon" aria-hidden="true"><use href="#i-layers"/></svg>Listing Category Master</a>
<a class="nav-item {{ $active === 'accommodation-types' ? 'active' : '' }}" href="{{ route('admin.accommodation-types.index') }}" @if ($active === 'accommodation-types') aria-current="page" @endif><svg class="icon" aria-hidden="true"><use href="#i-layers"/></svg>Accommodation Types</a>
<a class="nav-item {{ $active === 'offering-types' ? 'active' : '' }}" href="{{ route('admin.offering-types.index') }}" @if ($active === 'offering-types') aria-current="page" @endif><svg class="icon" aria-hidden="true"><use href="#i-layers"/></svg>Offering Types</a>
<a class="nav-item {{ $active === 'tour-types' ? 'active' : '' }}" href="{{ route('admin.tour-types.index') }}" @if ($active === 'tour-types') aria-current="page" @endif><svg class="icon" aria-hidden="true"><use href="#i-layers"/></svg>Tour Types</a>
<a class="nav-item {{ $active === 'attraction-types' ? 'active' : '' }}" href="{{ route('admin.attraction-types.index') }}" @if ($active === 'attraction-types') aria-current="page" @endif><svg class="icon" aria-hidden="true"><use href="#i-layers"/></svg>Attraction Types</a>
<a class="nav-item {{ $active === 'event-types' ? 'active' : '' }}" href="{{ route('admin.event-types.index') }}" @if ($active === 'event-types') aria-current="page" @endif><svg class="icon" aria-hidden="true"><use href="#i-layers"/></svg>Event Types</a>
<a class="nav-item {{ $active === 'product-categories' ? 'active' : '' }}" href="{{ route('admin.product-categories.index') }}" @if ($active === 'product-categories') aria-current="page" @endif><svg class="icon" aria-hidden="true"><use href="#i-layers"/></svg>Product Categories</a>
<a class="nav-item {{ $active === 'communities' ? 'active' : '' }}" href="{{ route('admin.communities.index') }}" @if ($active === 'communities') aria-current="page" @endif><svg class="icon" aria-hidden="true"><use href="#i-users"/></svg>Community Master</a>
<a class="nav-item {{ $active === 'airports' ? 'active' : '' }}" href="{{ route('admin.airports.index') }}" @if ($active === 'airports') aria-current="page" @endif><svg class="icon" aria-hidden="true"><use href="#i-map"/></svg>Airport Master</a>
<a class="nav-item {{ $active === 'headquarters' ? 'active' : '' }}" href="{{ route('admin.headquarters.index') }}" @if ($active === 'headquarters') aria-current="page" @endif><svg class="icon" aria-hidden="true"><use href="#i-map"/></svg>HQ Master</a>
<a class="nav-item {{ $active === 'rail-stations' ? 'active' : '' }}" href="{{ route('admin.rail-stations.index') }}" @if ($active === 'rail-stations') aria-current="page" @endif><svg class="icon" aria-hidden="true"><use href="#i-map"/></svg>Rail Station Master</a>
    </div>
</details>
<a class="nav-item {{ $active === 'villagers' ? 'active' : '' }}" href="{{ route('admin.villagers.index') }}" @if ($active === 'villagers') aria-current="page" @endif><svg class="icon" aria-hidden="true"><use href="#i-users"/></svg>Villagers
    @if ($pendingVillagerNavigationCount > 0)
        <span class="nav-count" aria-label="{{ $pendingVillagerNavigationCount }} pending villager {{ $pendingVillagerNavigationCount === 1 ? 'request' : 'requests' }}">{{ $pendingVillagerNavigationCount }}</span>
    @endif
</a>
<a class="nav-item {{ $active === 'tourists' ? 'active' : '' }}" href="{{ route('admin.tourists.index') }}" @if ($active === 'tourists') aria-current="page" @endif><svg class="icon" aria-hidden="true"><use href="#i-users"/></svg>Tourists</a>
@php($listingSections = ['tours', 'attractions', 'events', 'accommodations', 'offerings', 'local-businesses'])
<details class="master-menu listing-menu" @if (in_array($active, $listingSections, true)) open @endif>
    <summary class="nav-item master-menu-trigger listing-menu-trigger {{ in_array($active, $listingSections, true) ? 'active' : '' }}"><svg class="icon" aria-hidden="true"><use href="#i-list"/></svg><span>Listing</span><svg class="icon master-menu-chevron" aria-hidden="true" viewBox="0 0 24 24"><path d="m6 9 6 6 6-6"/></svg></summary>
    <div class="master-menu-links">
<a class="nav-item {{ $active === 'tours' ? 'active' : '' }}" href="{{ route('admin.tours.index') }}" @if ($active === 'tours') aria-current="page" @endif><svg class="icon" aria-hidden="true"><use href="#i-map"/></svg>Tours</a>
<a class="nav-item {{ $active === 'attractions' ? 'active' : '' }}" href="{{ route('admin.attractions.index') }}" @if ($active === 'attractions') aria-current="page" @endif><svg class="icon" aria-hidden="true"><use href="#i-map"/></svg>Attractions</a>
<a class="nav-item {{ $active === 'events' ? 'active' : '' }}" href="{{ route('admin.events.index') }}" @if ($active === 'events') aria-current="page" @endif><svg class="icon" aria-hidden="true"><use href="#i-list"/></svg>Events</a>
<a class="nav-item {{ $active === 'accommodations' ? 'active' : '' }}" href="{{ route('admin.accommodations.index') }}" @if ($active === 'accommodations') aria-current="page" @endif><svg class="icon" aria-hidden="true"><use href="#i-map"/></svg>Accommodations</a>
<a class="nav-item {{ $active === 'offerings' ? 'active' : '' }}" href="{{ route('admin.offerings.index') }}" @if ($active === 'offerings') aria-current="page" @endif><svg class="icon" aria-hidden="true"><use href="#i-layers"/></svg>Offerings</a>
<a class="nav-item {{ $active === 'local-businesses' ? 'active' : '' }}" href="{{ route('admin.local-businesses.index') }}" @if ($active === 'local-businesses') aria-current="page" @endif><svg class="icon" aria-hidden="true"><use href="#i-layers"/></svg>Local Businesses</a>
    </div>
</details>
<a class="nav-item {{ $active === 'announcements' ? 'active' : '' }}" href="{{ route('admin.announcements.create') }}" @if ($active === 'announcements') aria-current="page" @endif><svg class="icon" aria-hidden="true"><use href="#i-megaphone"/></svg>Announcements</a>
<a class="nav-item {{ $active === 'reports' ? 'active' : '' }}" href="{{ route('admin.reports.index') }}" @if ($active === 'reports') aria-current="page" @endif><svg class="icon" aria-hidden="true"><use href="#i-chart"/></svg>Reports</a>
