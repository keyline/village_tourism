<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Enquiry;
use App\Services\ContentModules;
use App\Services\Enquiries;
use App\Services\TouristCatalog;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;
use Illuminate\View\View;
use Symfony\Component\HttpKernel\Exception\HttpExceptionInterface;

class EnquiryController extends Controller
{
    public function index(Request $request, TouristCatalog $catalog): View
    {
        $labels = ContentModules::LABELS;
        $filters = $request->validate([
            'search' => ['nullable', 'string', 'max:100'],
            'status' => ['nullable', Rule::in(['pending', 'replied', 'needs_assignment'])],
            'module' => ['nullable', Rule::in(array_keys($labels))],
            'page' => ['nullable', 'integer', 'min:1', 'max:100000'],
        ]);

        return view('admin.enquiries.index', [
            'enquiries' => Enquiry::query()->with('listing')->withCount('recipients')
                ->when($filters['search'] ?? null, fn ($query, $search) => $query->where(fn ($query) => $query
                    ->where('listing_name', 'like', '%'.$search.'%')->orWhere('name', 'like', '%'.$search.'%')->orWhere('email', 'like', '%'.$search.'%')
                    ->orWhereHasMorph('listing', array_values(ContentModules::MODELS), function (Builder $listing, string $class) use ($catalog, $search): void {
                        $module = array_search($class, ContentModules::MODELS, true);
                        $listing->mergeConstraintsFrom($catalog->query($module))->where('name', 'like', '%'.$search.'%');
                    })))
                ->when($filters['status'] ?? null, fn ($query, $status) => $status === 'needs_assignment'
                    ? $query->where('status', 'pending')->whereDoesntHave('recipients') : $query->where('status', $status))
                ->when($filters['module'] ?? null, fn ($query, $module) => $query->where('module', $module))
                ->orderBy('status')->orderByDesc('id')->paginate(15)->withQueryString(),
            'filters' => $filters, 'listingLabels' => $labels,
            'admin' => $request->attributes->get('admin_identity')['user'],
        ]);
    }

    public function show(Request $request, Enquiry $enquiry, Enquiries $enquiries): View
    {
        return view('admin.enquiries.show', [
            'enquiry' => $enquiry->load(['listing', 'recipients.user:id,name', 'responder:id,name,role']),
            'candidates' => $enquiry->status === 'pending' && $enquiry->recipients->isEmpty()
                ? $enquiries->assignmentCandidates($enquiry)->with('user:id,name')->get()->sortBy('user.name') : collect(),
            'listingLabels' => ContentModules::LABELS,
            'admin' => $request->attributes->get('admin_identity')['user'],
        ]);
    }

    public function assign(Request $request, Enquiry $enquiry, Enquiries $enquiries): RedirectResponse
    {
        abort_if(array_diff(array_keys($request->except('_token')), ['villager_ids']) !== [], 422, 'Unexpected assignment fields.');
        $data = $request->validate([
            'villager_ids' => ['required', 'array', 'list', 'min:1', 'max:20'],
            'villager_ids.*' => ['required', 'integer', 'distinct'],
        ], [], ['villager_ids' => 'enterprises', 'villager_ids.*' => 'enterprise']);
        try {
            $enquiries->assignAsAdmin($request, $enquiry->id, $data['villager_ids']);
        } catch (HttpExceptionInterface $exception) {
            if ($exception->getStatusCode() !== 409) {
                throw $exception;
            }

            return redirect()->route('admin.enquiries.show', $enquiry)->with('status', $exception->getMessage());
        }

        return redirect()->route('admin.enquiries.show', $enquiry)->with('status', 'Enquiry assigned. The selected enterprises can respond in their inbox.');
    }

    public function reply(Request $request, Enquiry $enquiry, Enquiries $enquiries): RedirectResponse
    {
        abort_if(array_diff(array_keys($request->except('_token')), ['message']) !== [], 422, 'Unexpected reply fields.');
        $data = $request->validate(['message' => ['required', 'string', 'max:2000']]);
        try {
            $enquiries->replyAsAdmin($request, $enquiry->id, $data['message']);
        } catch (HttpExceptionInterface $exception) {
            if ($exception->getStatusCode() !== 409) {
                throw $exception;
            }

            return redirect()->route('admin.enquiries.show', $enquiry)->with('status', $exception->getMessage());
        }

        return redirect()->route('admin.enquiries.show', $enquiry)->with('status', 'Reply sent. The tourist can read it in My Activity.');
    }
}
