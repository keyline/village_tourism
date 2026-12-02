@props(['paginator'])
@if ($paginator->hasPages())
<nav {{ $attributes->class(['admin-pagination']) }} aria-label="Pagination">
<span>Showing {{ $paginator->firstItem() }}–{{ $paginator->lastItem() }} of {{ $paginator->total() }}</span>
<div>@if ($paginator->onFirstPage())<span aria-disabled="true">Previous</span>@else<a href="{{ $paginator->previousPageUrl() }}" rel="prev">Previous</a>@endif
<span>Page {{ $paginator->currentPage() }} of {{ $paginator->lastPage() }}</span>
@if ($paginator->hasMorePages())<a href="{{ $paginator->nextPageUrl() }}" rel="next">Next</a>@else<span aria-disabled="true">Next</span>@endif</div>
</nav>
@endif
@once<style>.admin-pagination,.admin-pagination>div{display:flex;flex-wrap:wrap;align-items:center;gap:12px}.admin-pagination{justify-content:space-between;margin-top:16px;color:#526558;font-size:.88rem}.admin-pagination a,.admin-pagination [aria-disabled]{padding:8px 12px;border:1px solid #dce6db;border-radius:8px}.admin-pagination a{color:#285b3c;text-decoration:none}.admin-pagination [aria-disabled]{opacity:.55}</style>@endonce
