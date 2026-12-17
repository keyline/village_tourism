@php
    $videoUrls = old('youtube_video_urls', $record?->youtube_video_urls ?? []);
    $videoUrls = is_array($videoUrls) ? $videoUrls : [];
@endphp
<fieldset class="content-videos" data-youtube-editor>
    <legend>{{ $videosLabel ?? 'YouTube videos (optional)' }}</legend>
    <p class="muted">Add up to 5 video links. Select a preview to open YouTube.</p>
    <input type="hidden" name="youtube_video_urls" value="">
    <div class="content-video-rows" data-video-rows>
        @foreach ($videoUrls as $index => $url)
            <div class="content-video-row" data-video-row>
                <label>Video link <input type="url" name="youtube_video_urls[]" value="{{ is_string($url) ? $url : '' }}" maxlength="2048" required data-video-input placeholder="https://www.youtube.com/watch?v=..."></label>
                <a class="content-video-preview" data-video-preview target="_blank" rel="noopener noreferrer" hidden><img alt="YouTube video thumbnail" loading="lazy" referrerpolicy="no-referrer"><span>Open on YouTube &#8599;</span></a>
                <button type="button" class="button secondary" data-remove-video>Remove</button>
                <p role="alert" data-video-error>@error('youtube_video_urls.'.$index){{ $message }}@enderror</p>
            </div>
        @endforeach
    </div>
    <button type="button" class="button secondary" data-add-video>Add video link</button>
    @error('youtube_video_urls')<p role="alert">{{ $message }}</p>@enderror
</fieldset>
<script src="{{ asset('content-videos.js') }}" defer></script>
