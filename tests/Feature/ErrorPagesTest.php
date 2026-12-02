<?php

namespace Tests\Feature;

use Illuminate\Support\Facades\Route;
use PHPUnit\Framework\Attributes\DataProvider;
use RuntimeException;
use Tests\TestCase;

class ErrorPagesTest extends TestCase
{
    /** @return array<string, array{int, string}> */
    public static function errorPages(): array
    {
        return [
            'unauthorized' => [401, 'Sign in to continue'],
            'forbidden' => [403, 'Access unavailable'],
            'not found' => [404, 'Page not found'],
            'server error' => [500, 'Something went wrong'],
        ];
    }

    #[DataProvider('errorPages')]
    public function test_error_page_shows_safe_message_without_exception_details(int $status, string $heading): void
    {
        config()->set('app.debug', false);
        Route::get('/test-error-page', function () use ($status): void {
            abort($status, 'Sensitive database connection details');
        });

        $this->get('/test-error-page')
            ->assertStatus($status)
            ->assertSee($heading)
            ->assertSee('ERROR '.$status)
            ->assertSee('href="/"', false)
            ->assertDontSee('Sensitive database connection details')
            ->assertDontSee('Stack trace');
    }

    public function test_unknown_path_uses_custom_404_page(): void
    {
        config()->set('app.debug', false);

        $this->get('/this-page-does-not-exist')
            ->assertNotFound()
            ->assertSee('Page not found');
    }

    public function test_unexpected_exception_uses_safe_500_page(): void
    {
        config()->set('app.debug', false);
        Route::get('/test-unexpected-error', function (): void {
            throw new RuntimeException('Sensitive server details');
        });

        $this->get('/test-unexpected-error')
            ->assertStatus(500)
            ->assertSee('Something went wrong')
            ->assertDontSee('Sensitive server details')
            ->assertDontSee('RuntimeException');
    }
}
