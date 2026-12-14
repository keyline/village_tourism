<?php

namespace App\Rules;

use App\Services\ListingDescription;
use Closure;
use Illuminate\Contracts\Validation\ValidationRule;

class MaxWords implements ValidationRule
{
    public const SHORT_DESCRIPTION = 50;

    public const DESCRIPTION = 500;

    public function __construct(public int $limit, public bool $html = false) {}

    public function validate(string $attribute, mixed $value, Closure $fail): void
    {
        if (is_string($value) && self::count($value, $this->html) > $this->limit) {
            $fail("The :attribute must not exceed {$this->limit} words.");
        }
    }

    public static function count(string $value, bool $html = false): int
    {
        if ($html) {
            $value = app(ListingDescription::class)->sanitize($value);
            $value = preg_replace('~<(?:br\b[^>]*|/(?:p|h2|h3|li|ul|ol|blockquote)\s*)>~iu', ' ', $value);
            $value = html_entity_decode(strip_tags($value), ENT_QUOTES | ENT_HTML5, 'UTF-8');
        }

        $count = preg_match_all('/[^\s\p{Z}\x{FEFF}]+/u', $value);

        return $count === false ? PHP_INT_MAX : $count;
    }
}
