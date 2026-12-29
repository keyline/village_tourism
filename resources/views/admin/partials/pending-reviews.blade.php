<details class="pending-reviews" data-pending-reviews>
    <summary aria-label="Pending reviews"><svg class="icon" aria-hidden="true" viewBox="0 0 24 24"><path d="M18 8a6 6 0 0 0-12 0c0 7-3 7-3 9h18c0-2-3-2-3-9M10 21h4"/></svg><span class="pending-reviews-label">Pending reviews</span><span class="pending-review-total" data-pending-total @if ($pendingReviews['total'] === 0) hidden @endif>{{ $pendingReviews['total'] }}</span></summary>
    <div class="pending-reviews-panel">
        <strong>Pending reviews</strong>
        <p>Refresh the page to update counts.</p>
        @foreach (['villagers' => 'Enterprises', ...\App\Services\ContentModules::LABELS] as $module => $label)
            <a href="{{ route('admin.'.$module.'.index', ['status' => 'pending']) }}"><span>{{ $label }}</span><span class="pending-review-total" data-pending-panel-count="{{ $module }}">{{ $pendingReviews['counts'][$module] }}</span></a>
        @endforeach
    </div>
</details>
