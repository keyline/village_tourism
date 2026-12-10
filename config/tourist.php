<?php

return [
    'otp_delivery' => env('TOURIST_OTP_DELIVERY', 'mail'),
    'otp_lifetime_seconds' => 300,
    'otp_resend_seconds' => 30,
    'otp_max_attempts' => 5,
    'session_lifetime_hours' => 720,
];
