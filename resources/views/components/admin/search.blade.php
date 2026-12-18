@props(['action', 'query' => '', 'placeholder' => 'Search records', 'showClear' => false])
<form method="get" action="{{ $action }}" {{ $attributes->class(['admin-search']) }} role="search">
    <div class="admin-search__field">
        <label for="admin-search-query">Search</label>
        <input id="admin-search-query" type="search" name="search" value="{{ $query }}" placeholder="{{ $placeholder }}">
    </div>
    {{ $slot }}
    <button type="submit">Search</button>
    @if ($query !== '' || $showClear)<a href="{{ $action }}">Clear</a>@endif
</form>
