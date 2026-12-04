<?php

return [
    'otp_driver' => env('VILLAGER_OTP_DRIVER', 'local'),
    'otp_lifetime_seconds' => 300,
    'otp_resend_seconds' => 60,
    'otp_max_attempts' => 5,
    'session_lifetime_hours' => (int) env('VILLAGER_SESSION_LIFETIME_HOURS', 720),
];
