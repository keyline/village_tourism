@props(['action', 'query' => '', 'placeholder' => 'Search records'])
<form method="get" action="{{ $action }}" {{ $attributes->class(['admin-search']) }} role="search">
<label for="admin-search-query">Search</label><input id="admin-search-query" type="search" name="search" value="{{ $query }}" placeholder="{{ $placeholder }}">
{{ $slot }}<button type="submit">Search</button>@if ($query !== '')<a href="{{ $action }}">Clear</a>@endif
</form>
@once<style>.admin-search{display:flex;flex-wrap:wrap;align-items:center;gap:10px}.admin-search label{font-weight:700;color:#365342}.admin-search input{min-width:180px;flex:1;padding:10px 12px;border:1px solid #bbcbbb;border-radius:8px}.admin-search button{padding:10px 15px;border:0;border-radius:8px;background:#285b3c;color:#fff;cursor:pointer}.admin-search a{color:#285b3c}</style>@endonce
