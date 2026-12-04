<x-auth-layout title="Verify login">
    <div class="auth-heading">
        <h1>Verify your login</h1>
        <p>Enter the six-digit verification code.</p>
    </div>
    @if (session('status'))<p class="admin-notice admin-notice-success" role="status">{{ session('status') }}</p>@endif
    @if ($localCode)<p>Local development code: <strong>{{ $localCode }}</strong></p>@endif
    @if ($secondsUntilResend === 0)<p>The previous code has expired. Request a new one.</p>@endif
    @if ($errors->any())<p id="otp-error" class="admin-notice admin-notice-error" role="alert">{{ $errors->first() }}</p>@endif
    <form class="auth-form" method="post" action="{{ route('admin.otp.store') }}">
        @csrf
        <div class="admin-form-field">
            <label for="code">Verification code</label>
            <input class="auth-code" id="code" name="code" inputmode="numeric" pattern="[0-9]{6}" maxlength="6" autocomplete="one-time-code" required autofocus aria-invalid="{{ $errors->has('code') ? 'true' : 'false' }}" @if ($errors->has('code')) aria-describedby="otp-error" @endif>
        </div>
        <button class="auth-button" type="submit">Verify</button>
    </form>
    <form class="auth-form" method="post" action="{{ route('admin.otp.resend') }}">
        @csrf
        <button class="auth-button secondary" id="resend-button" type="submit" data-seconds="{{ $secondsUntilResend }}" @disabled($secondsUntilResend > 0)>Resend OTP<span id="resend-countdown"></span></button>
    </form>
<script>
    const resendButton = document.getElementById('resend-button');
    const countdown = document.getElementById('resend-countdown');
    let seconds = Number(resendButton.dataset.seconds);
    function updateResendButton() {
        resendButton.disabled = seconds > 0;
        countdown.textContent = seconds > 0 ? ` (${Math.floor(seconds / 60)}:${String(seconds % 60).padStart(2, '0')})` : '';
        seconds = Math.max(0, seconds - 1);
    }
    updateResendButton();
    setInterval(updateResendButton, 1000);
</script>
</x-auth-layout>
