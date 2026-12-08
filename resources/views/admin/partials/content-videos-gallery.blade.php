@if ($record->youtube_video_urls)
    <div class="admin-form-full"><dt>YouTube videos</dt><dd class="content-video-gallery">
        @foreach ($record->youtube_video_urls as $url)
            @php($videoId = is_string($url) ? \App\Rules\YouTubeVideoUrl::videoId($url) : null)
            @if ($videoId)
                <a class="content-video-preview" href="https://www.youtube.com/watch?v={{ $videoId }}" target="_blank" rel="noopener noreferrer">
                    <img src="https://i.ytimg.com/vi/{{ $videoId }}/hqdefault.jpg" alt="YouTube video thumbnail" loading="lazy" referrerpolicy="no-referrer">
                    <span>Open on YouTube &#8599;</span>
                </a>
            @endif
        @endforeach
    </dd></div>
    <script src="{{ asset('content-videos.js') }}" defer></script>
@endif
