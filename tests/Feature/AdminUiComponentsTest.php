<?php

namespace Tests\Feature;

use App\Models\Accommodation;
use App\Models\AccommodationType;
use App\Models\District;
use App\Models\OfferingType;
use App\Models\State;
use App\Models\Taluka;
use App\Models\Tour;
use App\Models\TourPhoto;
use App\Models\Village;
use App\Services\ContentModules;
use Illuminate\Pagination\LengthAwarePaginator;
use Illuminate\Support\MessageBag;
use Illuminate\Support\ViewErrorBag;
use PHPUnit\Framework\Attributes\TestWith;
use Tests\TestCase;

class AdminUiComponentsTest extends TestCase
{
    public function test_list_controls_escape_input_and_preserve_search_in_page_links(): void
    {
        $paginator = new LengthAwarePaginator(range(1, 10), 25, 10, 2, ['path' => '/admin/records']);
        $paginator->appends(['search' => 'village']);

        $view = $this->blade('<x-admin.search action="/admin/records" query="<script>alert(1)</script>" /><x-admin.table :headers="[\'Name\', \'Status\']" /><x-admin.pagination :paginator="$paginator" />', compact('paginator'));

        $view->assertSee('name="search"', false);
        $view->assertSee('&lt;script&gt;alert(1)&lt;/script&gt;', false);
        $view->assertSee('No records found.');
        $view->assertSee('colspan="2"', false);
        $view->assertSee('Showing 11–20 of 25');
        $view->assertSee('search=village', false);
    }

    public function test_form_feedback_and_confirmation_render_accessibly(): void
    {
        $this->withSession(['status' => '<Saved>']);
        $errors = new ViewErrorBag;
        $errors->put('default', new MessageBag(['email' => 'Enter a valid email.']));
        view()->share('errors', $errors);

        $view = $this->blade('<x-admin.flash /><x-admin.form-field name="email" label="Email" type="email" required /><x-admin.confirm-dialog action="/admin/logout" title="Log out?" method="DELETE"><x-slot:trigger><button type="button">Log out</button></x-slot:trigger></x-admin.confirm-dialog>', compact('errors'));

        $view->assertSee('&lt;Saved&gt;', false);
        $view->assertSee('role="status"', false);
        $view->assertSee('aria-invalid="true"', false);
        $view->assertSee('Enter a valid email.');
        $view->assertSee('aria-labelledby=', false);
        $view->assertSee('name="_method" value="DELETE"', false);
    }

    #[TestWith(['tours', 'Jharkhand', 'jharkhand'])]
    #[TestWith(['attractions', 'Jharkhand', 'jharkhand'])]
    #[TestWith(['events', 'Jharkhand', 'jharkhand'])]
    #[TestWith(['accommodations', 'Jharkhand', 'jharkhand'])]
    #[TestWith(['offerings', 'Jharkhand', 'jharkhand'])]
    #[TestWith(['local-businesses', 'Jharkhand', 'jharkhand'])]
    #[TestWith(['tours', 'Odisha', 'odisha'])]
    #[TestWith(['attractions', 'Odisha', 'odisha'])]
    #[TestWith(['events', 'Odisha', 'odisha'])]
    #[TestWith(['accommodations', 'Odisha', 'odisha'])]
    #[TestWith(['offerings', 'Odisha', 'odisha'])]
    #[TestWith(['local-businesses', 'Odisha', 'odisha'])]
    public function test_saved_listing_previews_use_the_assigned_state_and_category_without_photos(string $module, string $state, string $region): void
    {
        $class = ContentModules::MODELS[$module];
        $record = new $class;
        $record->forceFill(['name' => '<script>unsafe</script>', 'description' => '<p>Village story</p><script>unsafe()</script>', 'types' => ['Natural Heritage']]);
        $record->setRelation('villages', collect([(new Village)->forceFill(['name' => 'Test village', 'state' => $state, 'district' => 'Test district'])]));
        $record->setRelation('photos', collect());
        $record->setRelation('accommodationType', new AccommodationType(['name' => 'Homestay']));
        $record->setRelation('offeringTypes', collect([new OfferingType(['name' => 'Handicrafts'])]));

        $view = $this->blade('<x-admin.listing-app-preview :record="$record" :module="$module" />', compact('record', 'module'));

        $view->assertSee('data-region="'.$region.'"', false);
        $view->assertSee('Test village, Test district, '.$state);
        $view->assertSee('xd-jharkhand-'.$module.'.svg');
        $view->assertSee('&lt;script&gt;unsafe&lt;/script&gt;', false);
        $view->assertSee('Village story');
        $view->assertDontSee('<script>', false);
        $view->assertDontSee('data-preview-photo', false);
    }

    public function test_accommodation_preview_uses_taluka_location_when_no_village_is_assigned(): void
    {
        $taluka = (new Taluka)->setRelation('state', (new State)->forceFill(['name' => 'Odisha']))->setRelation('district', (new District)->forceFill(['name' => 'Koraput']));
        $record = (new Accommodation(['name' => 'Hill lodge']))->setRelation('taluka', $taluka)->setRelation('villages', collect())->setRelation('photos', collect())->setRelation('accommodationType', null);

        $view = $this->blade('<x-admin.listing-app-preview :record="$record" module="accommodations" />', compact('record'));

        $view->assertSee('data-region="odisha"', false);
        $view->assertSee('Koraput, Odisha');
    }

    public function test_preview_handles_unmapped_tours_and_uses_private_record_photo_urls(): void
    {
        $record = (new Tour(['name' => 'Unmapped tour']))->forceFill(['id' => 42])->setRelation('villages', collect())->setRelation('photos', collect());
        $empty = $this->blade('<x-admin.listing-app-preview :record="$record" module="tours" />', compact('record'));
        $empty->assertSee('State not assigned')->assertSee('Location not assigned')->assertSee('data-region="neutral"', false);

        $record->setRelation('photos', collect([(new TourPhoto)->forceFill(['id' => 9])]));
        $photo = $this->blade('<x-admin.listing-app-preview :record="$record" module="tours" />', compact('record'));
        $photo->assertSee(route('admin.tours.photos.show', [$record, $record->photos->first(), 'thumbnail']));
        $photo->assertSee(route('admin.tours.photos.show', [$record, $record->photos->first(), 'original']));
        $photo->assertSee('data-preview-photo', false);
    }

    public function test_listing_photo_thumbnails_open_in_the_shared_modal(): void
    {
        $record = (new Tour(['name' => 'Village tour']))->forceFill(['id' => 42]);
        $record->setRelation('photos', collect([(new TourPhoto(['description' => 'Village gathering']))->forceFill(['id' => 9])]));
        $photoRoute = 'admin.tours.photos.show';
        $view = $this->blade('@include("admin.partials.content-photo-previews", ["record" => $record, "photoRoute" => $photoRoute]) @include("admin.partials.content-photo-gallery", ["record" => $record, "photoRoute" => $photoRoute, "galleryId" => "tour-gallery"])', compact('record', 'photoRoute'));

        $view->assertSee('href="'.route($photoRoute, [$record, $record->photos->first(), 'original']).'" data-photo-viewer-open', false);
        $view->assertSee('data-photo-caption="Village gathering"', false);
        $view->assertSee('<dialog class="content-photo-viewer" data-photo-viewer', false);
        $view->assertSee('dialog.showModal()', false);
        $view->assertDontSee('target="_blank"', false);
        $view->assertDontSee('Open full resolution photo in a new tab');
    }
}
