<?php

use App\Services\PushDevices;
use Illuminate\Foundation\Inspiring;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\Schedule;

Artisan::command('inspire', function () {
    $this->comment(Inspiring::quote());
})->purpose('Display an inspiring quote');

Schedule::call(fn () => app(PushDevices::class)->dispatchPending())->name('dispatch-push-deliveries')->everyMinute()->withoutOverlapping();
