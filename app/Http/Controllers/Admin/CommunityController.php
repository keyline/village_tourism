<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Community;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Log;
use Illuminate\Validation\Rule;
use Illuminate\View\View;

class CommunityController extends Controller
{
    public function index(Request $request): View
    {
        $search = trim($request->string('search')->toString());
        $communities = Community::query()
            ->when($search !== '', fn ($query) => $query->where('name', 'like', "%{$search}%"))
            ->orderBy('name')->orderBy('id')->paginate(15)->withQueryString();

        return view('admin.communities.index', ['communities' => $communities, 'search' => $search, 'admin' => $request->attributes->get('admin_identity')['user']]);
    }

    public function create(Request $request): View
    {
        return view('admin.communities.form', ['admin' => $request->attributes->get('admin_identity')['user']]);
    }

    public function store(Request $request): RedirectResponse
    {
        Community::create($this->validatedCommunity($request));

        return redirect()->route('admin.communities.index')->with('status', 'Community added.');
    }

    public function edit(Request $request, Community $community): View
    {
        abort_if($community->status !== 'active', 409);

        return view('admin.communities.form', ['community' => $community, 'admin' => $request->attributes->get('admin_identity')['user']]);
    }

    public function update(Request $request, Community $community): RedirectResponse
    {
        abort_if($community->status !== 'active', 409);
        $community->update($this->validatedCommunity($request, $community));

        return redirect()->route('admin.communities.index')->with('status', 'Community updated.');
    }

    public function disable(Request $request, Community $community): RedirectResponse
    {
        abort_if($request->except(['_token', '_method']) !== [], 422);
        $adminId = $request->attributes->get('admin_identity')['user']->id;
        $updated = Community::query()->whereKey($community->id)->where('status', 'active')->update([
            'status' => 'disabled', 'disabled_at' => now(), 'disabled_by' => $adminId,
        ]);
        abort_if($updated === 0, 409);
        Log::info('Community disabled.', ['community_id' => $community->id, 'admin_id' => $adminId]);

        return redirect()->route('admin.communities.index')->with('status', 'Community disabled.');
    }

    public function enable(Request $request, Community $community): RedirectResponse
    {
        abort_if($request->except(['_token', '_method']) !== [], 422);
        $updated = Community::query()->whereKey($community->id)->where('status', 'disabled')->update([
            'status' => 'active', 'disabled_at' => null, 'disabled_by' => null,
        ]);
        abort_if($updated === 0, 409);
        Log::info('Community enabled.', ['community_id' => $community->id, 'admin_id' => $request->attributes->get('admin_identity')['user']->id]);

        return redirect()->route('admin.communities.index')->with('status', 'Community enabled.');
    }

    /** @return array{name: string} */
    private function validatedCommunity(Request $request, ?Community $community = null): array
    {
        abort_if(array_diff(array_keys($request->except(['_token', '_method'])), ['name']) !== [], 422);

        return $request->validate([
            'name' => ['required', 'string', 'min:2', 'max:150', 'not_regex:/[<>\pC]/u', Rule::unique('communities')->ignore($community?->id)],
        ]);
    }
}
