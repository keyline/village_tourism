<?php

namespace App\Rules;

use Closure;
use Illuminate\Contracts\Validation\ValidationRule;

class PhoneNumber implements ValidationRule
{
    public const MESSAGE = 'Enter a valid 10-digit Indian mobile number starting with 6, 7, 8, or 9.';

    public const HTML_PATTERN = '[6-9][0-9]{9}';

    public function validate(string $attribute, mixed $value, Closure $fail): void
    {
        if (! is_string($value) || ! preg_match('/\\A'.self::HTML_PATTERN.'\\z/', $value)) {
            $fail(self::MESSAGE);
        }
    }
}
