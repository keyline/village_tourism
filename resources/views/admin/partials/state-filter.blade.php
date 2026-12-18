<label class="state-filter">State
    <select name="state_id">
        <option value="">All states</option>
        @foreach ($states as $state)
            <option value="{{ $state->id }}" @selected((string) ($selectedStateId ?? '') === (string) $state->id)>{{ $state->name }}</option>
        @endforeach
    </select>
</label>
