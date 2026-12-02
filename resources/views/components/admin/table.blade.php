@props(['headers' => [], 'emptyMessage' => 'No records found.'])
<div {{ $attributes->class(['admin-table-wrap']) }}>
<table class="admin-table"><thead><tr>@foreach ($headers as $header)<th scope="col">{{ $header }}</th>@endforeach</tr></thead>
<tbody>@if (trim((string) $slot) !== ''){{ $slot }}@else<tr><td colspan="{{ max(1, count($headers)) }}" class="admin-table-empty">{{ $emptyMessage }}</td></tr>@endif</tbody></table>
</div>
@once<style>.admin-table-wrap{width:100%;overflow-x:auto;border:1px solid #e1e8df;border-radius:12px}.admin-table{width:100%;border-collapse:collapse;text-align:left}.admin-table th,.admin-table td{padding:13px 16px;border-bottom:1px solid #edf0eb}.admin-table th{background:#f5f8f3;color:#365342;font-size:.82rem}.admin-table tr:last-child td{border-bottom:0}.admin-table-empty{text-align:center;color:#647368;padding:28px!important}</style>@endonce
