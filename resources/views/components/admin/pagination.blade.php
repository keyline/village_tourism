@props(['paginator', 'always' => false])
@if ($paginator->hasPages() || ($always && $paginator->total() > 0))
<nav {{ $attributes->class(['admin-pagination']) }} aria-label="Pagination">
<span>Showing {{ $paginator->firstItem() }}–{{ $paginator->lastItem() }} of {{ $paginator->total() }}</span>
<div>@if ($paginator->onFirstPage())<span aria-disabled="true">Previous</span>@else<a href="{{ $paginator->previousPageUrl() }}" rel="prev">Previous</a>@endif
<span>Page {{ $paginator->currentPage() }} of {{ $paginator->lastPage() }}</span>
@if ($paginator->hasMorePages())<a href="{{ $paginator->nextPageUrl() }}" rel="next">Next</a>@else<span aria-disabled="true">Next</span>@endif</div>
</nav>
@endif
