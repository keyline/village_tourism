<?php

namespace Tests\Feature;

use App\Rules\MaxWords;
use Illuminate\Support\Facades\Validator;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

class MaxWordsTest extends TestCase
{
    /** @return array<string, array{string, int, bool, bool}> */
    public static function descriptions(): array
    {
        return [
            'short boundary' => [implode(' ', array_fill(0, 50, 'word')), 50, false, true],
            'short overflow' => [implode(' ', array_fill(0, 51, 'word')), 50, false, false],
            'long boundary' => [implode(' ', array_fill(0, 500, 'word')), 500, false, true],
            'long overflow' => [implode(' ', array_fill(0, 501, 'word')), 500, false, false],
            'unicode whitespace' => ["  ???\t?????\nheritage\u{00A0}craft\u{2003}local\u{0085}makers\u{FEFF}today  ", 7, false, true],
            'unicode whitespace overflow' => ["???\t?????\nheritage\u{00A0}craft\u{2003}local\u{0085}makers\u{FEFF}today", 6, false, false],
            'punctuation and hyphens' => ["Village-based maker's trail.", 3, false, true],
            'plain text does not strip tags' => ['one<p>two</p>three', 1, false, true],
            'empty text' => [" \t\n\u{00A0}", 1, false, true],
            'formatted visible boundary' => ['<h2>Local heritage</h2><p>Hand<strong>made</strong> crafts</p><ul><li>Village walks</li><li>Meet makers</li></ul>', 8, true, true],
            'formatted visible overflow' => ['<p>one</p><p>two</p><p>three</p>', 2, true, false],
            'entities and breaks' => ['<p>one&nbsp;two<br>three</p>', 3, true, true],
            'formatting does not inflate count' => ['<p><strong>Local</strong> <a href="https://example.test/long-url">craft</a></p>', 2, true, true],
            'blocked content is ignored' => ['<p>Local craft</p><script>one two three</script>', 2, true, true],
            'malformed utf8 is rejected' => ["one\xFFtwo", 50, false, false],
        ];
    }

    #[DataProvider('descriptions')]
    public function test_validates_visible_words(string $text, int $limit, bool $html, bool $valid): void
    {
        $validator = Validator::make(['description' => $text], ['description' => ['string', new MaxWords($limit, $html)]]);

        $this->assertSame($valid, $validator->passes());
        if (! $valid) {
            $this->assertSame("The description must not exceed {$limit} words.", $validator->errors()->first('description'));
        }
    }
}
