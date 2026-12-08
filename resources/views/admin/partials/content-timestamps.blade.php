<dl class="content-timestamps" aria-label="Listing timeline (IST)">
    @foreach (['Created' => $record->created_at, 'Last updated' => $record->updated_at, 'Approved' => $record->status === 'approved' ? $record->reviewed_at : null] as $label => $timestamp)
        <div>
            <dt>{{ $label }}</dt>
            <dd>@if ($timestamp)<time datetime="{{ $timestamp->toIso8601String() }}">{{ $timestamp->copy()->timezone('Asia/Kolkata')->format('d M Y, h:i A T') }}</time>@else {{ $label === 'Approved' ? 'Not currently approved' : 'Not recorded' }} @endif</dd>
        </div>
    @endforeach
</dl>
