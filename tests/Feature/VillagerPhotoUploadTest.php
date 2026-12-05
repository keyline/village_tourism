<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\Listing;
use App\Models\VillagerProfile;
use App\Services\ListingPhotos;
use App\Services\VillagerSession;
use Illuminate\Filesystem\FilesystemAdapter;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Mockery;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

class VillagerPhotoUploadTest extends TestCase
{
    use RefreshDatabase;

    private function signIn(VillagerProfile $owner): void
    {
        $this->withToken(app(VillagerSession::class)->issue($owner->phone));
    }

    /** @param list<string|UploadedFile> $photos
     * @return array<string, mixed>
     */
    private function details(array $photos, int $version = 0): array
    {
        return [
            'title' => 'Village crafts', 'description' => 'Discover crafts handmade by our local village artists.',
            'type' => 'product', 'category_id' => Category::factory()->create()->id,
            'price' => 250, 'price_unit' => 'piece', 'photos' => $photos, 'submission_version' => $version,
        ];
    }

    /** @return array<string, array{string, string}> */
    public static function imageFormats(): array
    {
        return ['jpeg' => ['jpeg', 'image/jpeg'], 'png' => ['png', 'image/png'], 'webp' => ['webp', 'image/webp']];
    }

    #[DataProvider('imageFormats')]
    public function test_uploads_are_reencoded_private_and_readable_by_the_owner(string $extension, string $mime): void
    {
        Storage::fake('local');
        Storage::fake('public');
        $owner = VillagerProfile::factory()->create(['approval_status' => 'approved']);
        $this->signIn($owner);
        $file = UploadedFile::fake()->image('original.'.$extension, 40, 20);
        file_put_contents($file->getRealPath(), "\n<?php unsafe_payload ?>", FILE_APPEND);

        $response = $this->post('/api/v1/villager/listings', $this->details([$file]), ['Accept' => 'application/json'])
            ->assertCreated()->assertJsonPath('data.status', 'pending');
        $photo = $response->json('data.photos.0');
        $this->assertTrue(ListingPhotos::isStored($photo));
        $this->assertDatabaseHas('listings', ['id' => $response->json('data.id'), 'status' => 'pending']);
        Storage::disk('local')->assertExists($photo);
        Storage::disk('public')->assertDirectoryEmpty('/');
        $stored = Storage::disk('local')->get($photo);
        $this->assertStringNotContainsString('unsafe_payload', $stored);
        $this->assertSame($mime, getimagesizefromstring($stored)['mime']);
        $this->get('/api/v1/villager/photos/'.basename($photo), ['Accept' => 'application/json'])
            ->assertOk()->assertHeader('Content-Type', $mime)->assertHeader('X-Content-Type-Options', 'nosniff')
            ->assertHeader('Cache-Control', 'no-store, private')->assertStreamedContent($stored);
        $this->getJson('/api/v1/villager/listings/'.$response->json('data.id'))->assertOk()->assertJsonPath('data.photos.0', $photo);
    }

    public function test_multipart_edit_preserves_order_replaces_removed_files_and_requires_review_again(): void
    {
        Storage::fake('local');
        $owner = VillagerProfile::factory()->create(['approval_status' => 'approved']);
        $this->signIn($owner);
        $data = $this->details([UploadedFile::fake()->image('one.jpg'), UploadedFile::fake()->image('two.png')]);
        $created = $this->post('/api/v1/villager/listings', $data, ['Accept' => 'application/json'])->assertCreated();
        $id = $created->json('data.id');
        [$one, $two] = $created->json('data.photos');
        Listing::findOrFail($id)->forceFill(['status' => 'approved', 'reviewed_at' => now()])->save();

        $updated = $this->post('/api/v1/villager/listings/'.$id, [
            ...$data, '_method' => 'PUT', 'submission_version' => 1,
            'photos' => [$two, UploadedFile::fake()->image('three.webp')],
        ], ['Accept' => 'application/json'])->assertOk()->assertJsonPath('data.photos.0', $two)
            ->assertJsonPath('data.status', 'pending')->assertJsonPath('data.submission_version', 2);
        $three = $updated->json('data.photos.1');
        Storage::disk('local')->assertExists([$two, $three]);
        Storage::disk('local')->assertMissing($one);
        $this->get('/api/v1/villager/photos/'.basename($one), ['Accept' => 'application/json'])->assertNotFound();
        $this->assertDatabaseHas('listings', ['id' => $id, 'reviewed_at' => null]);

        $this->putJson('/api/v1/villager/listings/'.$id, [...$data, 'submission_version' => 2, 'photos' => [$three, $two]])
            ->assertOk()->assertJsonPath('data.photos', [$three, $two]);
        Storage::disk('local')->assertExists([$two, $three]);
        $this->assertCount(2, Storage::disk('local')->allFiles('listing-photos'));
        $this->postJson('/api/v1/villager/listings/'.$id.'/deactivate', ['submission_version' => 3])->assertOk();
        $this->post('/api/v1/villager/listings/'.$id.'/reactivate', [
            ...$data, 'submission_version' => 4, 'photos' => [$two, UploadedFile::fake()->image('four.png')],
        ], ['Accept' => 'application/json'])->assertOk()->assertJsonPath('data.photos.0', $two)->assertJsonPath('data.status', 'pending');
        Storage::disk('local')->assertMissing($three);
    }

    public function test_cross_account_access_and_reusing_another_listings_photos_are_rejected(): void
    {
        Storage::fake('local');
        $owner = VillagerProfile::factory()->create(['approval_status' => 'approved']);
        $this->signIn($owner);
        $data = $this->details([UploadedFile::fake()->image('one.png')]);
        $created = $this->post('/api/v1/villager/listings', $data, ['Accept' => 'application/json'])->assertCreated();
        $photo = $created->json('data.photos.0');
        $this->postJson('/api/v1/villager/listings', [...$data, 'photos' => [$photo]])->assertUnprocessable()->assertJsonValidationErrors('photos.0');
        $other = VillagerProfile::factory()->create(['approval_status' => 'approved']);
        $this->signIn($other);
        $this->getJson('/api/v1/villager/photos/'.basename($photo))->assertNotFound();
        $this->postJson('/api/v1/villager/listings', [...$data, 'photos' => [$photo]])->assertUnprocessable()->assertJsonValidationErrors('photos.0');
        $this->post('/api/v1/villager/listings/'.$created->json('data.id'), [
            ...$data, '_method' => 'PUT', 'submission_version' => 1,
        ], ['Accept' => 'application/json'])->assertNotFound();
        Storage::disk('local')->assertExists($photo);
        $this->assertDatabaseCount('listings', 1);
    }

    public function test_invalid_or_oversized_uploads_never_write_files(): void
    {
        Storage::fake('local');
        $owner = VillagerProfile::factory()->create(['approval_status' => 'approved']);
        $this->signIn($owner);
        $data = $this->details([]);
        foreach ([
            UploadedFile::fake()->createWithContent('fake.jpg', '<?php echo "test";'),
            UploadedFile::fake()->createWithContent('unsafe.svg', '<svg xmlns="http://www.w3.org/2000/svg"/>'),
            UploadedFile::fake()->image('oversize.png')->size(5121),
            UploadedFile::fake()->image('animated.gif'),
            UploadedFile::fake()->createWithContent('broken.png', "\x89PNG\r\n\x1a\ninvalid"),
        ] as $file) {
            $this->post('/api/v1/villager/listings', [...$data, 'photos' => [$file]], ['Accept' => 'application/json'])
                ->assertUnprocessable()->assertJsonValidationErrors('photos.0');
        }
        $this->post('/api/v1/villager/listings', [...$data, 'photos' => array_map(
            fn (int $i): UploadedFile => UploadedFile::fake()->image('photo'.$i.'.png'), range(1, 5)
        )], ['Accept' => 'application/json'])->assertUnprocessable()->assertJsonValidationErrors('photos');
        $this->assertDatabaseCount('listings', 0);
        Storage::disk('local')->assertDirectoryEmpty('/');
    }

    public function test_large_images_are_resized_for_low_bandwidth_viewing(): void
    {
        Storage::fake('local');
        $owner = VillagerProfile::factory()->create(['approval_status' => 'approved']);
        $this->signIn($owner);
        $response = $this->post('/api/v1/villager/listings', $this->details([
            UploadedFile::fake()->image('large.jpg', 3200, 1800),
        ]), ['Accept' => 'application/json'])->assertCreated();

        $size = getimagesizefromstring(Storage::disk('local')->get($response->json('data.photos.0')));
        $this->assertSame(1600, $size[0]);
        $this->assertSame(900, $size[1]);
        $this->assertCount(1, Storage::disk('local')->allFiles('listing-photos'));
    }

    public function test_excessive_pixel_dimensions_are_rejected_before_decoding_or_writing(): void
    {
        Storage::fake('local');
        $owner = VillagerProfile::factory()->create(['approval_status' => 'approved']);
        $this->signIn($owner);
        $image = UploadedFile::fake()->image('original.png')->getContent();
        $large = substr_replace($image, pack('NN', 5000, 5000), 16, 8);
        $file = UploadedFile::fake()->createWithContent('large.png', $large);

        $this->post('/api/v1/villager/listings', $this->details([$file]), ['Accept' => 'application/json'])
            ->assertUnprocessable()->assertJsonValidationErrors('photos.0');

        $this->assertDatabaseCount('listings', 0);
        Storage::disk('local')->assertDirectoryEmpty('/');
    }

    public function test_failed_submission_cleans_new_files_and_preserves_saved_photos(): void
    {
        Storage::fake('local');
        $owner = VillagerProfile::factory()->create(['approval_status' => 'approved']);
        $this->signIn($owner);
        $data = $this->details([UploadedFile::fake()->image('original.png')]);
        $created = $this->post('/api/v1/villager/listings', $data, ['Accept' => 'application/json'])->assertCreated();
        $photo = $created->json('data.photos.0');
        $id = $created->json('data.id');
        $this->post('/api/v1/villager/listings/'.$id, [
            ...$data, '_method' => 'PUT', 'submission_version' => 1,
            'photos' => [UploadedFile::fake()->image('new.png'), 'listing-photos/00000000-0000-0000-0000-000000000000.jpg'],
        ], ['Accept' => 'application/json'])->assertUnprocessable()->assertJsonValidationErrors('photos.1');
        $this->assertSame([$photo], Listing::findOrFail($id)->photos);
        $this->assertSame([$photo], Storage::disk('local')->allFiles('listing-photos'));

        $this->post('/api/v1/villager/listings/'.$id, [
            ...$data, '_method' => 'PUT', 'submission_version' => 99, 'photos' => [UploadedFile::fake()->image('stale.png')],
        ], ['Accept' => 'application/json'])->assertConflict();
        $this->assertSame([$photo], Storage::disk('local')->allFiles('listing-photos'));
    }

    public function test_storage_failure_returns_a_retryable_error_without_creating_a_listing(): void
    {
        $owner = VillagerProfile::factory()->create(['approval_status' => 'approved']);
        $this->signIn($owner);
        $disk = Mockery::mock(FilesystemAdapter::class);
        $disk->shouldReceive('put')->once()->andReturn(false);
        $disk->shouldReceive('delete')->once()->andReturn(true);
        Storage::shouldReceive('disk')->with('local')->twice()->andReturn($disk);

        $this->post('/api/v1/villager/listings', $this->details([
            UploadedFile::fake()->image('photo.png'),
        ]), ['Accept' => 'application/json'])->assertServiceUnavailable()
            ->assertJsonPath('message', 'Could not save your photos. Please try again.');

        $this->assertDatabaseCount('listings', 0);
    }

    public function test_photo_access_requires_an_active_approved_authenticated_owner(): void
    {
        Storage::fake('local');
        $path = '/api/v1/villager/photos/00000000-0000-0000-0000-000000000000.jpg';
        $this->getJson($path)->assertUnauthorized();
        $owner = VillagerProfile::factory()->create(['approval_status' => 'pending']);
        $this->signIn($owner);
        $this->getJson($path)->assertForbidden();
        $data = $this->details([UploadedFile::fake()->image('blocked.png')]);
        $this->post('/api/v1/villager/listings', $data, ['Accept' => 'application/json'])->assertForbidden();
        $owner->forceFill(['approval_status' => 'approved'])->save();
        $owner->user->forceFill(['is_active' => false])->save();
        $this->getJson($path)->assertForbidden();
        $this->post('/api/v1/villager/listings', $data, ['Accept' => 'application/json'])->assertForbidden();
        Storage::disk('local')->assertDirectoryEmpty('/');
        $this->assertDatabaseCount('listings', 0);
    }
}
