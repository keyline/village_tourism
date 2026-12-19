<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\AppBanner;
use App\Models\State;
use App\Services\AppBannerImages;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Collection;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\Rule;
use Illuminate\View\View;
use Symfony\Component\HttpFoundation\StreamedResponse;

class AppBannerController extends Controller
{
    public function index(Request $request): View
    {
        $states = $this->states();
        $data = $request->validate(['state' => ['nullable', Rule::in(['both', ...$states->modelKeys()])]]);
        $filter = $data['state'] ?? '';
        $banners = AppBanner::query()->with('stateRecord');
        if ($filter !== '') {
            $banners->forState($filter === 'both' ? null : (int) $filter);
        }

        return view('admin.app-banners.index', [
            'banners' => $banners->displayOrder()->paginate(15)->withQueryString(),
            'states' => $states,
            'stateFilter' => (string) $filter,
            'admin' => $request->attributes->get('admin_identity')['user'],
        ]);
    }

    public function create(Request $request): View
    {
        return view('admin.app-banners.form', ['states' => $this->states(), 'destinations' => AppBanner::DESTINATIONS, 'admin' => $request->attributes->get('admin_identity')['user']]);
    }

    public function edit(Request $request, AppBanner $appBanner): View
    {
        return view('admin.app-banners.form', ['banner' => $appBanner, 'states' => $this->states($appBanner), 'destinations' => AppBanner::DESTINATIONS, 'admin' => $request->attributes->get('admin_identity')['user']]);
    }

    public function store(Request $request, AppBannerImages $images): RedirectResponse
    {
        return $this->save($request, $images);
    }

    public function update(Request $request, AppBanner $appBanner, AppBannerImages $images): RedirectResponse
    {
        return $this->save($request, $images, $appBanner);
    }

    public function image(AppBanner $appBanner): StreamedResponse
    {
        abort_unless(Storage::disk('local')->exists($appBanner->image_path), 404);

        return Storage::disk('local')->response($appBanner->image_path, null, ['Content-Type' => 'image/jpeg', 'Cache-Control' => 'private, no-store', 'X-Content-Type-Options' => 'nosniff']);
    }

    /** @return Collection<int, State> */
    private function states(?AppBanner $banner = null): Collection
    {
        return State::query()->where(function (Builder $query) use ($banner): void {
            $query->where('status', 'active')->whereIn('name', AppBanner::STATE_NAMES);
            if ($banner?->state_id !== null) {
                $query->orWhereKey($banner->state_id);
            }
        })->orderBy('name')->get(['id', 'name', 'status']);
    }

    private function save(Request $request, AppBannerImages $images, ?AppBanner $banner = null): RedirectResponse
    {
        abort_if(array_diff(array_keys($request->except(['_token', '_method'])), ['eyebrow', 'title', 'tagline', 'button_text', 'destination', 'state_id', 'sort_order', 'status', 'image', ...($banner ? ['version'] : [])]) !== [], 422);
        $data = $request->validate([
            'eyebrow' => ['nullable', 'string', 'max:40', 'not_regex:/[<>\pC]/u'],
            'title' => ['required', 'string', 'max:80', 'not_regex:/[<>\x00-\x09\x0B\x0C\x0E-\x1F\x7F]/u'],
            'tagline' => ['nullable', 'string', 'max:140', 'not_regex:/[<>\pC]/u'],
            'button_text' => ['required', 'string', 'max:40', 'not_regex:/[<>\pC]/u'],
            'destination' => ['required', Rule::in(array_keys(AppBanner::DESTINATIONS))],
            'state_id' => ['nullable', 'integer', 'min:1', Rule::in($this->states($banner)->modelKeys())],
            'sort_order' => ['required', 'integer', 'min:0', 'max:65535'],
            'status' => ['required', Rule::in(['active', 'inactive'])],
            'image' => [$banner ? 'sometimes' : 'required', 'file', 'image', 'mimes:jpg,jpeg,png,webp', 'extensions:jpg,jpeg,png,webp', 'max:5120'],
            'version' => [$banner ? 'required' : 'prohibited', 'integer', 'min:1'],
        ]);
        $adminId = $request->attributes->get('admin_identity')['user']->id;
        $newPath = $request->hasFile('image') ? $images->store($request->file('image')) : null;
        $oldPath = null;
        try {
            $saved = DB::transaction(function () use ($data, $banner, $newPath, $adminId, &$oldPath): AppBanner {
                if ($banner) {
                    $record = AppBanner::query()->lockForUpdate()->findOrFail($banner->id);
                    abort_if($record->version !== (int) $data['version'], 409, 'This banner has changed. Reload the page before saving.');
                    $oldPath = $newPath ? $record->image_path : null;
                } else {
                    $record = new AppBanner;
                }
                $record->fill(collect($data)->except(['image', 'version'])->all());
                if ($newPath) {
                    $record->image_path = $newPath;
                }
                $record->forceFill([
                    'created_by' => $record->exists ? $record->created_by : $adminId,
                    'updated_by' => $adminId,
                    'version' => $record->exists ? $record->version + 1 : 1,
                ])->save();

                return $record;
            });
        } catch (\Throwable $exception) {
            if ($newPath) {
                Storage::disk('local')->delete($newPath);
            }
            throw $exception;
        }
        if ($oldPath) {
            Storage::disk('local')->delete($oldPath);
        }
        Log::info('App banner saved.', ['app_banner_id' => $saved->id, 'admin_id' => $adminId, 'status' => $saved->status, 'state_id' => $saved->state_id, 'version' => $saved->version]);

        return redirect()->route('admin.app-banners.index')->with('status', $banner ? 'Banner updated. Refresh Explore in the app to see the change.' : 'Banner added. Refresh Explore in the app to see it.');
    }
}
