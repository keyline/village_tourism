<!doctype html>
<html lang="en">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="color-scheme" content="light">
    <title>Super Admin Login | Village Tourism</title>
    <style>
        :root { font-family: Arial, Helvetica, sans-serif; color: #17352e; background: #f3f6f2; }
        * { box-sizing: border-box; }
        body { margin: 0; min-height: 100vh; }
        .page { min-height: 100vh; display: grid; grid-template-columns: minmax(0, 1.1fr) minmax(360px, .9fr); }
        .intro { position: relative; display: flex; flex-direction: column; justify-content: space-between; padding: clamp(28px, 5vw, 72px); color: #fff; background: linear-gradient(135deg, #103e32, #1d674b); overflow: hidden; }
        .intro::after { content: ""; position: absolute; width: 520px; height: 520px; right: -180px; bottom: -220px; border: 80px solid rgba(255,255,255,.07); border-radius: 50%; }
        .brand { display: flex; align-items: center; gap: 12px; font-size: 16px; font-weight: 700; letter-spacing: .02em; z-index: 1; }
        .brand-mark { display: grid; place-items: center; width: 40px; height: 40px; border: 1px solid rgba(255,255,255,.55); border-radius: 12px; font-size: 21px; }
        .intro-content { max-width: 570px; z-index: 1; }
        .eyebrow { margin: 0 0 22px; color: #b8d8c9; font-size: 12px; font-weight: 700; letter-spacing: .2em; text-transform: uppercase; }
        h1 { margin: 0; font-size: clamp(38px, 4.5vw, 66px); line-height: 1.1; letter-spacing: -.045em; }
        .intro-content p:last-child { max-width: 430px; margin: 24px 0 0; color: #d6e9dd; font-size: 17px; line-height: 1.65; }
        .intro-footer { position: relative; z-index: 1; color: #b8d8c9; font-size: 13px; }
        .form-side { display: grid; place-items: center; padding: 36px 24px; }
        .card { width: min(100%, 420px); }
        .tag { display: inline-block; margin-bottom: 25px; padding: 8px 12px; border-radius: 999px; color: #286347; background: #e3eee5; font-size: 12px; font-weight: 700; letter-spacing: .06em; text-transform: uppercase; }
        h2 { margin: 0 0 10px; font-size: 34px; letter-spacing: -.04em; }
        .subtitle { margin: 0 0 34px; color: #65766e; line-height: 1.55; }
        label { display: block; margin: 0 0 9px; font-size: 14px; font-weight: 700; }
        .field { margin-bottom: 22px; }
        input { width: 100%; height: 52px; padding: 0 15px; border: 1px solid #cbd8ce; border-radius: 10px; outline: none; background: #fff; color: #17352e; font: inherit; }
        input:focus { border-color: #287a54; box-shadow: 0 0 0 3px rgba(40,122,84,.14); }
        input::placeholder { color: #91a198; }
        .help { margin: -8px 0 24px; color: #65766e; font-size: 13px; line-height: 1.5; }
        button { width: 100%; min-height: 52px; border: 0; border-radius: 10px; background: #176644; color: #fff; font: inherit; font-weight: 700; cursor: pointer; }
        button:hover { background: #105438; }
        button:focus-visible { outline: 3px solid #9bc5aa; outline-offset: 3px; }
        .note { margin-top: 25px; color: #76877e; font-size: 13px; line-height: 1.5; text-align: center; }
        @media (max-width: 800px) { .page { grid-template-columns: 1fr; } .intro { min-height: 240px; padding: 28px; } .intro-content h1 { font-size: 34px; } .intro-content p:last-child, .intro-footer { display: none; } .form-side { padding: 46px 24px 60px; } }
    </style>
</head>
<body>
    <main class="page">
        <section class="intro" aria-label="Village Tourism introduction">
            <div class="brand"><span class="brand-mark" aria-hidden="true">⌂</span><span>Village Tourism</span></div>
            <div class="intro-content">
                <p class="eyebrow">Bangla Natok · Administration</p>
                <h1>Welcome to the heart of village tourism.</h1>
                <p>Manage communities, experiences, and approvals from one dedicated workspace.</p>
            </div>
            <div class="intro-footer">Super Admin Portal</div>
        </section>

        <section class="form-side" aria-labelledby="login-title">
            <div class="card">
                <span class="tag">Restricted access</span>
                <h2 id="login-title">Sign in</h2>
                <p class="subtitle">Enter your Super Admin credentials to continue.</p>
                <form method="post" action="{{ url('/admin/login') }}">
                    @csrf
                    <div class="field">
                        <label for="email">Email address</label>
                        <input id="email" name="email" type="email" value="{{ old('email') }}" placeholder="admin@example.com" autocomplete="username" required>
                    </div>
                    <div class="field">
                        <label for="password">Password</label>
                        <input id="password" name="password" type="password" placeholder="Enter your password" autocomplete="current-password" required>
                    </div>
                    <p class="help">A verification code will be required after your password is confirmed.</p>
                    <button type="submit">Continue securely</button>
                </form>
                <p class="note">This portal is for authorized administration only.</p>
            </div>
        </section>
    </main>
</body>
</html>
