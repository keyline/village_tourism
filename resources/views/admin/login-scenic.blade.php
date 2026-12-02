<!doctype html>
<html lang="en">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Super Admin Login | Village Tourism</title>
    <style>
        :root { font-family: Arial, Helvetica, sans-serif; color: #272a29; background: #e7e9e7; }
        * { box-sizing: border-box; }
        body { margin: 0; min-height: 100vh; padding: clamp(12px, 2.5vw, 32px); }
        .page { position: relative; min-height: calc(100vh - clamp(24px, 5vw, 64px)); overflow: hidden; border-radius: 0 0 20px 20px; background: #fafafa; box-shadow: 0 18px 50px #27332c16; }
        .accent { position: absolute; z-index: 3; top: 0; left: 0; width: 10px; height: 82px; background: #162d25; }
        .content { position: relative; z-index: 2; width: min(100% - 40px, 340px); margin: 0 auto; padding: clamp(74px, 10vh, 110px) 0 245px; text-align: center; }
        .brand { margin-bottom: 9px; font-size: clamp(29px, 4vw, 39px); font-weight: 700; letter-spacing: -.075em; line-height: 1; }
        .brand span { color: #78977c; font-weight: 400; }
        .brand-sub { margin: 0 0 26px; color: #8a948d; font-size: 10px; font-weight: 700; letter-spacing: .24em; text-transform: uppercase; }
        .intro { max-width: 260px; margin: 0 auto 42px; color: #8c928e; font-size: 13px; line-height: 1.55; }
        form { text-align: left; }
        label { display: block; margin-bottom: 7px; color: #707a73; font-size: 12px; }
        .field { margin-bottom: 22px; }
        input { width: 100%; height: 39px; border: 0; border-bottom: 1px solid #c9d0cb; border-radius: 0; outline: none; background: transparent; color: #283a30; font: inherit; font-size: 14px; }
        input:focus { border-bottom: 2px solid #537b61; }
        input::placeholder { color: #b2b9b3; }
        button { width: 100%; min-height: 43px; margin-top: 6px; border: 0; background: #d5ab2f; color: #fff; font: inherit; font-size: 11px; font-weight: 700; letter-spacing: .16em; text-transform: uppercase; cursor: pointer; }
        button:hover { background: #bc9020; }
        button:focus-visible { outline: 3px solid #467a5a; outline-offset: 3px; }
        .after { margin: 21px 0 0; color: #838d85; font-size: 11px; line-height: 1.6; }
        .landscape { position: absolute; right: 0; bottom: 0; left: 0; width: 100%; height: min(35vh, 300px); min-height: 190px; display: block; }
        @media (max-width: 600px) { .page { min-height: calc(100vh - 24px); } .content { padding-top: 80px; padding-bottom: 210px; } .landscape { height: 200px; } }
    </style>
</head>
<body>
    <main class="page">
        <div class="accent" aria-hidden="true"></div>
        <section class="content" aria-labelledby="login-title">
            <div class="brand" id="login-title">village<span>tourism</span></div>
            <p class="brand-sub">Bangla Natok · Super Admin</p>
            <p class="intro">A place to care for village experiences, communities and the journeys they inspire.</p>
            <x-admin.flash />
            <form method="post" action="{{ route('admin.login.store') }}">
                @csrf
                <x-admin.form-field name="email" label="Email address" type="email" id="email" autocomplete="username" placeholder="Enter your email address" required />
                <x-admin.form-field name="password" label="Password" type="password" id="password" autocomplete="current-password" placeholder="Enter your password" required />
                <button type="submit">Sign in</button>
            </form>
            <p class="after">For authorized administration only.<br>A verification code follows password confirmation.</p>
        </section>
        <svg class="landscape" viewBox="0 0 1440 320" preserveAspectRatio="xMidYMax slice" role="img" aria-label="Illustrated Indian village with tiled-roof houses, trees and a courtyard">
            <defs>
                <linearGradient id="village-sky" x2="0" y2="1"><stop stop-color="#fafafa"/><stop offset="1" stop-color="#f2e8d7"/></linearGradient>
                <linearGradient id="ground" x2="0" y2="1"><stop stop-color="#d8c7a4"/><stop offset="1" stop-color="#b99b72"/></linearGradient>
                <pattern id="tiles" width="17" height="10" patternUnits="userSpaceOnUse"><path d="M0 9H17M0 0q8 9 17 0" fill="none" stroke="#9c6043" stroke-width="1.5" opacity=".55"/></pattern>
            </defs>
            <rect width="1440" height="320" fill="url(#village-sky)"/>
            <circle cx="1120" cy="58" r="30" fill="#e7c987" opacity=".5"/>
            <path d="M0 184q175-30 310 5t286-2q188-38 341 1t503-2v134H0Z" fill="#d8ddc9"/>
            <path d="M0 227q259-21 503 12t438-6q261-37 499 5v82H0Z" fill="url(#ground)"/>
            <path d="M572 320q109-87 227-87 102 0 237 87" fill="#dbc8a7" opacity=".85"/>
            <path d="M638 320q89-68 173-68t181 68" fill="#ead8b7" opacity=".8"/>
            <g transform="translate(64 117)">
                <rect x="20" y="71" width="240" height="120" fill="#d5a974"/>
                <rect x="39" y="89" width="202" height="102" fill="#e8c594"/>
                <path d="M0 76 61 20h173l49 56Z" fill="#a85f40"/>
                <path d="M0 76 61 20h173l49 56Z" fill="url(#tiles)"/>
                <path d="M50 72 73 34h152l33 38" fill="none" stroke="#7e4835" stroke-width="5"/>
                <rect x="102" y="117" width="50" height="74" fill="#76513a"/><path d="M107 122h40v69h-40Z" fill="#8c6242"/>
                <rect x="185" y="111" width="37" height="35" fill="#5e7770" stroke="#f4ddad" stroke-width="6"/>
                <path d="M200 111v35m-15-18h37" stroke="#f4ddad" stroke-width="3"/>
                <path d="M21 191h248" stroke="#8d7455" stroke-width="5"/>
            </g>
            <g transform="translate(955 135)">
                <rect x="17" y="57" width="209" height="119" fill="#d8b083"/>
                <path d="M0 62 43 13h171l35 49Z" fill="#98583e"/>
                <path d="M0 62 43 13h171l35 49Z" fill="url(#tiles)"/>
                <path d="M17 62h209" stroke="#754636" stroke-width="6"/>
                <rect x="83" y="103" width="46" height="73" fill="#70513b"/>
                <rect x="158" y="95" width="36" height="34" fill="#6c867f" stroke="#f3dfb5" stroke-width="6"/>
                <path d="M176 95v34m-18-17h36" stroke="#f3dfb5" stroke-width="3"/>
                <path d="M8 176h228" stroke="#957457" stroke-width="5"/>
            </g>
            <g transform="translate(492 176)">
                <rect x="16" y="41" width="130" height="80" fill="#e3bf8b"/>
                <path d="M0 45 32 8h108l24 37Z" fill="#aa6848"/>
                <path d="M0 45 32 8h108l24 37Z" fill="url(#tiles)"/>
                <rect x="70" y="72" width="29" height="49" fill="#7a5741"/>
            </g>
            <g fill="#54775b">
                <path d="M1242 210q-45-21-35-56-37-13-20-47-13-39 23-55 10-39 47-27 35-19 53 15 44-4 45 36 32 22 11 54 9 39-34 49-35 35-90 31Z"/>
                <path d="M390 212q-37-17-28-47-29-15-17-40-6-33 28-44 19-30 46-12 35-11 48 17 34 8 27 40 23 24-2 45-9 39-54 41Z"/>
            </g>
            <g fill="#75936c" opacity=".75"><circle cx="1234" cy="80" r="31"/><circle cx="1294" cy="72" r="34"/><circle cx="414" cy="114" r="28"/></g>
            <path d="M1278 172v148M416 188v132" stroke="#725d43" stroke-width="15"/>
            <g fill="#6a835c"><path d="M0 298q136-28 269 8v14H0Zm1119 11q139-41 321-8v19h-321Z"/></g>
            <g fill="#c89c5d"><ellipse cx="780" cy="283" rx="6" ry="3"/><ellipse cx="830" cy="297" rx="8" ry="4"/><ellipse cx="716" cy="307" rx="6" ry="3"/></g>
        </svg>
    </main>
</body>
</html>
