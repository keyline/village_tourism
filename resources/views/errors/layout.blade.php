<div>
    <!-- It is not the man who has too little, but the man who craves more, that is poor. - Seneca -->
</div>
<!doctype html>
<html lang="en">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="robots" content="noindex, nofollow">
    <meta name="theme-color" content="#183c31">
    <title>@yield('code') | Village Tourism</title>
    <style>
        :root { font-family: Arial, Helvetica, sans-serif; color: #284031; background: #f3f5f0; }
        * { box-sizing: border-box; }
        body { min-height: 100vh; margin: 0; display: grid; grid-template-rows: auto 1fr auto; }
        .topbar { display: flex; align-items: center; justify-content: space-between; gap: 16px; padding: 23px clamp(20px, 5vw, 72px); }
        .brand { display: inline-flex; align-items: center; gap: 10px; color: #214533; font-size: 17px; font-weight: 800; letter-spacing: -.05em; text-decoration: none; }
        .mark { width: 35px; height: 35px; display: grid; place-items: center; border-radius: 10px; background: #d9b965; color: #22472f; }
        .mark svg { width: 22px; height: 22px; fill: none; stroke: currentColor; stroke-width: 1.8; stroke-linecap: round; stroke-linejoin: round; }
        .area { display: grid; place-items: center; padding: 24px 20px 50px; }
        .card { width: min(100%, 540px); overflow: hidden; border: 1px solid #e3e9df; border-radius: 20px; background: #fff; box-shadow: 0 20px 60px #25463313; text-align: center; }
        .art { position: relative; height: 170px; overflow: hidden; background: linear-gradient(155deg, #214d38, #3b684c); }
        .art::before { content: ''; position: absolute; width: 310px; height: 310px; top: -240px; right: -30px; border: 1px solid #ffffff35; border-radius: 50%; box-shadow: 0 0 0 44px #ffffff0b, 0 0 0 88px #ffffff08; }
        .art svg { position: absolute; right: 0; bottom: 0; width: 100%; height: 130px; }
        .content { padding: 28px clamp(24px, 6vw, 58px) 43px; }
        .code { display: inline-block; padding: 6px 11px; border-radius: 999px; background: #eef4e9; color: #4c7955; font-size: 11px; font-weight: 800; letter-spacing: .12em; }
        h1 { margin: 15px 0 10px; color: #1c3b2b; font-size: clamp(26px, 5vw, 36px); letter-spacing: -.055em; line-height: 1.15; }
        .message { max-width: 350px; margin: 0 auto; color: #708477; font-size: 14px; line-height: 1.65; }
        .action { display: inline-flex; align-items: center; gap: 8px; margin-top: 25px; padding: 12px 17px; border-radius: 9px; background: #d9b965; color: #253a2b; font-size: 12px; font-weight: 800; text-decoration: none; }
        .action:hover, .action:focus-visible { background: #eccd78; }
        .action svg { width: 16px; height: 16px; fill: none; stroke: currentColor; stroke-width: 2; stroke-linecap: round; stroke-linejoin: round; }
        .footer { padding: 0 20px 24px; color: #91a093; font-size: 11px; text-align: center; }
        :focus-visible { outline: 3px solid #a0b879; outline-offset: 3px; }
        @media (max-width: 520px) { .topbar { padding: 20px; } .area { padding-top: 10px; } .art { height: 145px; } .content { padding-bottom: 35px; } }
    </style>
</head>
<body>
    <header class="topbar">
        <a class="brand" href="/"><span class="mark"><svg viewBox="0 0 24 24" aria-hidden="true"><path d="m3 10 9-7 9 7v10a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1V10Z"/><path d="M9 21v-7h6v7"/></svg></span>village tourism</a>
    </header>
    <main class="area">
        <section class="card" aria-labelledby="error-title">
            <div class="art" aria-hidden="true">
                <svg viewBox="0 0 540 130" preserveAspectRatio="xMidYMax slice"><path fill="#93b58a" d="M0 74q130-35 270 6t270-18v68H0Z"/><path fill="#6f9a72" d="M0 101q160-23 299 8t241-12v33H0Z"/><circle cx="414" cy="29" r="19" fill="#e6ce8b"/><path fill="#e6c393" d="M132 130V59l46-33 46 33v71ZM314 130V76l38-28 38 28v54Z"/><path fill="#a76847" d="m118 62 60-48 60 48Zm183 17 51-42 51 42Z"/><path fill="#78533c" d="M168 130V91h22v39ZM343 130V99h18v31Z"/><path stroke="#426b46" stroke-width="8" d="M473 130V52"/><circle cx="470" cy="47" r="25" fill="#4c7951"/></svg>
            </div>
            <div class="content">
                <span class="code">ERROR @yield('code')</span>
                <h1 id="error-title">@yield('heading')</h1>
                <p class="message">@yield('message')</p>
                <a class="action" href="@yield('actionHref', '/')">@yield('actionText', 'Go to home') <svg viewBox="0 0 24 24" aria-hidden="true"><path d="M5 12h14M13 6l6 6-6 6"/></svg></a>
            </div>
        </section>
    </main>
    <footer class="footer">Village Tourism · For authorized administration only</footer>
</body>
</html>
