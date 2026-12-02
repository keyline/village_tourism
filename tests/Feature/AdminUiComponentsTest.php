<?php

namespace Tests\Feature;

use Illuminate\Pagination\LengthAwarePaginator;
use Illuminate\Support\MessageBag;
use Illuminate\Support\ViewErrorBag;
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
}
