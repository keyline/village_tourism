<?php

return [
    'initial_email' => env('SUPER_ADMIN_EMAIL', 'alolika@keylines.in'),
    'initial_password' => env('SUPER_ADMIN_PASSWORD'),
    'jwt_key' => env('ADMIN_JWT_KEY'),
    'jwt_issuer' => env('APP_URL', 'http://localhost'),
    'jwt_audience' => 'setu-super-admin',
    'otp_delivery' => env('ADMIN_OTP_DELIVERY', 'mail'),
    'otp_database_preview' => (bool) env('ADMIN_OTP_DATABASE_PREVIEW', false),
    'local_otp' => '123456',
];
