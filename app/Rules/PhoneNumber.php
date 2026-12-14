<?php

namespace App\Rules;

use Closure;
use Illuminate\Contracts\Validation\ValidationRule;

class PhoneNumber implements ValidationRule
{
    public const MESSAGE = 'Enter one valid phone number with 7-15 digits. Spaces, hyphens, parentheses and a leading + are allowed.';

    public const HTML_PATTERN = '(?: )*(?=(?:[^0-9]*[0-9]){7,15}[^0-9]*$)\\+?(?:[0-9]+|\\([0-9]+\\))(?:[ \\-]?(?:[0-9]+|\\([0-9]+\\)))*(?: )*';

    public function validate(string $attribute, mixed $value, Closure $fail): void
    {
        if (! is_string($value) || ! preg_match('/\\A'.self::HTML_PATTERN.'\\z/', trim($value))) {
            $fail(self::MESSAGE);
        }
    }
}
