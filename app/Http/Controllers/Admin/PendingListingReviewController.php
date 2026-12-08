<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Services\ContentModules;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;
use Illuminate\View\View;

class PendingListingReviewController extends Controller
{
    public function __invoke(Request $request): View
    {
        $filters = $request->validate([
            'search' => ['nullable', 'string', 'max:100'],
            'type' => ['nullable', Rule::in(array_keys(ContentModules::MODELS))],
        ]);
        $union = null;
        foreach (ContentModules::MODELS as $module => $model) {
            if (! empty($filters['type']) && $filters['type'] !== $module) {
                continue;
            }
            $query = $model::query()->where('status', 'pending')
                ->when($filters['search'] ?? null, fn ($query, $search) => $query->where('name', 'like', '%'.$search.'%'))
                ->select(['id', 'name', 'created_at', 'updated_at'])->selectRaw('? as module', [$module])->toBase();
            $union = $union === null ? $query : $union->unionAll($query);
        }
        $listings = DB::query()->fromSub($union, 'pending_listings')
            ->orderByDesc('updated_at')->orderBy('module')->orderByDesc('id')->paginate(15)->withQueryString();
        $listings->through(function (object $listing): object {
            $listing->created_at = Carbon::parse($listing->created_at);
            $listing->updated_at = Carbon::parse($listing->updated_at);

            return $listing;
        });

        return view('admin.pending-listing-reviews', [
            'listings' => $listings, 'filters' => $filters, 'listingLabels' => ContentModules::LABELS,
            'admin' => $request->attributes->get('admin_identity')['user'],
        ]);
    }
}
