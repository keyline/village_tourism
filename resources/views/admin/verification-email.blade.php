<!doctype html>
<html lang="en">
<head><meta charset="utf-8"><title>SETU sign-in verification</title></head>
<body style="margin:0;padding:32px 16px;background:#fcf4e7;color:#332b25;font-family:Arial,Helvetica,sans-serif;">
    <table role="presentation" cellpadding="0" cellspacing="0" style="width:100%;max-width:560px;margin:0 auto;background:#ffffff;border:1px solid #e2c9b8;border-radius:12px;">
        <tr><td style="padding:28px 32px 16px;border-bottom:1px solid #e2c9b8;color:#92411a;font-size:20px;font-weight:700;letter-spacing:.08em;">{{ config('app.name') }}</td></tr>
        <tr><td style="padding:28px 32px;">
            <h1 style="margin:0 0 18px;color:#92411a;font-size:22px;line-height:1.3;">Verify your sign-in</h1>
            <p style="margin:0 0 16px;font-size:14px;line-height:1.6;">Hello {{ $recipientName }},</p>
            <p style="margin:0 0 20px;font-size:14px;line-height:1.6;">Use the code below to complete your Super Admin sign-in.</p>
            <p style="margin:0 0 20px;padding:16px;background:#fff0cc;color:#92411a;border-radius:8px;font-size:28px;font-weight:700;letter-spacing:.24em;text-align:center;">{{ $code }}</p>
            <p style="margin:0 0 16px;font-size:14px;line-height:1.6;">This code expires in 2 minutes and can be used only once.</p>
            <p style="margin:0;color:#71675e;font-size:13px;line-height:1.6;">If you did not request this code, you can ignore this email. Do not share the code with anyone.</p>
        </td></tr>
        <tr><td style="padding:18px 32px;border-top:1px solid #e2c9b8;color:#71675e;font-size:12px;">SETU Administration</td></tr>
    </table>
</body>
</html>
