<!doctype html>
<html lang="en">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Verify login | SETU</title>
    <style>body{font-family:Arial,sans-serif;background:#e7e9e7;min-height:100vh;display:grid;place-items:center;margin:0;color:#283a30}main{background:white;padding:28px;width:min(90vw,370px);border-radius:10px;box-shadow:0 15px 50px #27332c16}h1{margin:0 0 8px;font-size:27px}p{font-size:13px;line-height:1.5}label{display:block;margin:18px 0 6px;font-size:12px;font-weight:700}input,button{box-sizing:border-box;width:100%;min-height:44px;padding:9px 12px;font:inherit;font-size:13px;border-radius:6px}input{border:1px solid #bbcbbb;margin:0 0 14px}button{margin:0 0 10px}button{background:#d5ab2f;color:white;border:0;cursor:pointer}.error{color:#9b3028}</style>
</head>
<body>
<main>
    <h1>Verify your login</h1>
    <p>Enter the six-digit verification code.</p>
    @if (session('status'))
        <p role="status">{{ session('status') }}</p>
    @endif
    @if ($localCode)
        <p>Local development code: <strong>{{ $localCode }}</strong></p>
    @endif
    @if ($secondsUntilResend === 0)
        <p>The previous code has expired. Request a new one.</p>
    @endif
    @if ($errors->any())
        <p class="error" role="alert">{{ $errors->first() }}</p>
    @endif
    <form method="post" action="{{ route('admin.otp.store') }}">
        @csrf
        <label for="code">Verification code</label>
        <input id="code" name="code" inputmode="numeric" pattern="[0-9]{6}" maxlength="6" autocomplete="one-time-code" required autofocus>
        <button type="submit">Verify</button>
    </form>
    <form method="post" action="{{ route('admin.otp.resend') }}">
        @csrf
        <button id="resend-button" type="submit" data-seconds="{{ $secondsUntilResend }}" @disabled($secondsUntilResend > 0)>Resend OTP<span id="resend-countdown"></span></button>
    </form>
</main>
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
</body>
</html>
