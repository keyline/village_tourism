<?php

namespace Tests\Feature;

use App\Rules\YouTubeVideoUrl;
use Illuminate\Support\Facades\Validator;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

class ContentYouTubeVideosTest extends TestCase
{
    public static function videoLinks(): array
    {
        return [
            ['https://youtu.be/dQw4w9WgXcQ', 'dQw4w9WgXcQ'],
            ['https://www.youtube.com/watch?v=dQw4w9WgXcQ&t=3', 'dQw4w9WgXcQ'],
            ['https://m.youtube.com/shorts/aqz-KE-bpKQ', 'aqz-KE-bpKQ'],
            ['https://youtube.com/live/aqz-KE-bpKQ', 'aqz-KE-bpKQ'],
            ['https://www.youtube-nocookie.com/embed/aqz-KE-bpKQ', 'aqz-KE-bpKQ'],
            ['http://youtu.be/dQw4w9WgXcQ', null],
            ['https://youtu.be', null],
            ['https://youtube.com/watch?v[]=dQw4w9WgXcQ', null],
            ['https://youtube.com/playlist?list=PL123', null],
            ['https://youtube.com.evil.test/watch?v=dQw4w9WgXcQ', null],
            ['https://evil.test@youtube.com/watch?v=dQw4w9WgXcQ', null],
            ['https://youtube.com:8443/watch?v=dQw4w9WgXcQ', null],
            ['javascript:alert(1)', null],
        ];
    }

    #[DataProvider('videoLinks')]
    public function test_only_safe_video_links_can_produce_a_preview(string $url, ?string $id): void
    {
        $this->assertSame($id, YouTubeVideoUrl::videoId($url));
        $validator = Validator::make(['link' => $url], ['link' => [new YouTubeVideoUrl]]);
        $this->assertSame($id !== null, $validator->passes());
        if ($id === null) {
            $this->assertSame('Enter a valid HTTPS YouTube video link.', $validator->errors()->first('link'));
        }
    }
}
