<?php

return [
    'initial_email' => env('SUPER_ADMIN_EMAIL', 'alolika@keylines.in'),
    'initial_password' => env('SUPER_ADMIN_PASSWORD'),
    'jwt_key' => env('ADMIN_JWT_KEY'),
    'jwt_issuer' => env('APP_URL', 'http://localhost'),
    'jwt_audience' => 'village-tourism-super-admin',
    'local_otp' => '123456',
];
