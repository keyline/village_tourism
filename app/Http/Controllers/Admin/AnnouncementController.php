<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Http\Requests\StoreAnnouncementRequest;
use App\Models\Announcement;
use App\Models\District;
use App\Models\Event;
use App\Models\State;
use App\Models\Village;
use App\Models\VillagerProfile;
use Carbon\CarbonImmutable;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\View\View;

class AnnouncementController extends Controller
{
    public function index(Request $request): View
    {
        return view('admin.announcements.index', [
            'announcements' => Announcement::query()->with(['event:id,name', 'state:id,name', 'district:id,name'])
                ->withCount(['villages', 'selectedVillagers'])->latest('id')->paginate(15),
            'admin' => $request->attributes->get('admin_identity')['user'],
        ]);
    }

    public function create(Request $request): View
    {
        return view('admin.announcements.create', [
            'states' => State::query()->where('status', 'active')->orderBy('name')->get(['id', 'name']),
            'districts' => District::query()->where('status', 'active')->orderBy('name')->get(['id', 'state_id', 'name']),
            'villages' => Village::query()->active()->whereNotNull('state_id')->whereNotNull('district_id')->orderBy('name')->get(['id', 'district_id', 'name']),
            'events' => Event::query()->where('status', 'approved')->with('villages:id')->orderBy('name')->get(['id', 'name']),
            'audiences' => collect([
                'all_users' => 'All Users',
                'tourists' => 'Tourists',
                'villagers' => 'Enterprises',
                'selected_users' => 'Selected Users',
            ])->map(fn (string $name, string $id): object => (object) ['id' => $id, 'name' => $name])->values(),
            'villagers' => VillagerProfile::query()->where('approval_status', 'approved')
                ->whereHas('user', fn ($query) => $query->where('role', 'villager')->where('is_active', true))
                ->with(['user:id,name', 'villages:id'])->get(['id', 'user_id', 'village_id'])
                ->map(fn (VillagerProfile $profile): object => (object) [
                    'id' => $profile->id,
                    'name' => $profile->user->name,
                    'village_ids' => collect([$profile->village_id])->merge($profile->villages->modelKeys())->filter()->unique()->values()->all(),
                ])->sortBy('name')->values(),
            'admin' => $request->attributes->get('admin_identity')['user'],
        ]);
    }

    public function store(StoreAnnouncementRequest $request): RedirectResponse
    {
        $data = $request->validated();
        $now = now();
        $scheduled = $data['sending_type'] === 'schedule_later';
        $announcement = DB::transaction(function () use ($request, $data, $now, $scheduled): Announcement {
            $announcement = new Announcement;
            $announcement->fill([
                ...collect($data)->only(['title', 'message', 'priority', 'target_audiences', 'sending_type', 'state_id', 'district_id', 'event_id'])->all(),
                'starts_at' => $scheduled ? CarbonImmutable::parse($data['from_date'], 'Asia/Kolkata')->startOfDay()->utc() : $now,
                'ends_at' => $scheduled ? CarbonImmutable::parse($data['to_date'], 'Asia/Kolkata')->endOfDay()->utc() : null,
                'expires_at' => CarbonImmutable::createFromFormat('Y-m-d\TH:i', $data['expires_at'], 'Asia/Kolkata')->utc(),
            ]);
            $announcement->forceFill(['created_by' => $request->attributes->get('admin_identity')['user']->id])->save();
            $announcement->villages()->sync($data['village_ids'] ?? []);
            $announcement->selectedVillagers()->sync(in_array('selected_users', $data['target_audiences'], true) ? $data['selected_villager_ids'] : []);
            Log::info('Announcement created.', [
                'announcement_id' => $announcement->id,
                'admin_id' => $announcement->created_by,
                'target_audiences' => $announcement->target_audiences,
                'sending_type' => $announcement->sending_type,
            ]);

            return $announcement;
        }, 3);

        return redirect()->route('admin.announcements.show', $announcement)
            ->with('status', $scheduled ? 'Announcement scheduled.' : 'Announcement is available now.');
    }

    public function show(Request $request, Announcement $announcement): View
    {
        return view('admin.announcements.show', [
            'announcement' => $announcement->load(['event', 'state', 'district', 'villages:id,name', 'selectedVillagers.user:id,name', 'creator:id,name']),
            'admin' => $request->attributes->get('admin_identity')['user'],
        ]);
    }
}
