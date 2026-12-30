<!doctype html>
<html lang="en">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="color-scheme" content="light">
    <title>Super Admin Login | {{ config('app.name') }}</title>
    <x-brand-head />
    <style>
        :root{color:#21352b;background:#e7e5de}
        *{box-sizing:border-box}
        body{margin:0;min-height:100vh}
        button,input{font:inherit}
        .shell{display:grid;grid-template-columns:minmax(0,1.06fr) minmax(440px,.94fr);min-height:100vh;max-width:1800px;margin:auto;background:#f7f6f0;box-shadow:0 15px 70px #28362a18}
        .story{position:relative;display:flex;flex-direction:column;justify-content:space-between;min-height:100vh;overflow:hidden;background:#193e34;color:#f8f1dd;padding:clamp(28px,3.5vw,60px)}
        .story:before{content:"";position:absolute;inset:0;background:radial-gradient(circle at 74% 28%,#e6bb7e24,transparent 36%),linear-gradient(135deg,#082c2640,transparent 58%);pointer-events:none}
        .story>*{position:relative;z-index:1}
        .story-copy{max-width:640px;padding:56px 0 180px}
        .eyebrow{display:flex;align-items:center;gap:14px;margin-bottom:18px;color:#e6c99a;font-size:10px;font-weight:700;letter-spacing:.12em;text-transform:uppercase}
        .eyebrow:before{content:"";width:35px;height:1px;background:#d6b57d}
        .story h1{max-width:630px;margin:0;font-size:clamp(28px,3.1vw,44px);font-weight:700;line-height:1.18;letter-spacing:-.8px}
        .story h1 em{color:#e0b981;font-style:normal;font-weight:inherit}
        .story-copy p{max-width:385px;margin:16px 0 0;color:#d0dbce;font-size:12px;line-height:1.5}
        .story-foot{display:flex;align-items:center;justify-content:space-between;gap:16px;border-top:1px solid #e8e9d433;padding-top:20px;color:#d1d9cf;font-size:11px;letter-spacing:.04em}
        .story-foot strong{font-weight:600;color:#e8c593}
        .art{position:absolute;z-index:0;left:0;right:0;bottom:72px;width:100%;height:min(42vh,400px)}
        .workspace{display:flex;flex-direction:column;min-width:0;padding:clamp(28px,3.5vw,60px) clamp(28px,5.8vw,100px)}
        .topline{display:flex;align-items:center;justify-content:space-between;gap:10px;color:#68786e;font-size:10px;font-weight:600;letter-spacing:.1em;text-transform:uppercase}
        .topline .status{display:flex;align-items:center;gap:9px;color:#365d45;letter-spacing:.08em}
        .status:before{content:"";width:7px;height:7px;border-radius:50%;background:#7bb87b;box-shadow:0 0 0 4px #7bb87b20}
        .login{width:min(100%,420px);margin:auto}
        .access-label{display:inline-flex;align-items:center;gap:10px;margin-bottom:16px;color:#806135;font-size:11px;font-weight:700;letter-spacing:.18em;text-transform:uppercase}
        .access-label:before{content:"";width:28px;height:1px;background:#b99a63}
        .login h2{margin:0;font-size:26px;font-weight:700;letter-spacing:-.8px;line-height:1.18;color:#1d392d}
        .login-intro{margin:10px 0 24px;color:#738077;font-size:12px;line-height:1.5}
        .login form{display:grid;gap:14px}
        .login .admin-form-field{gap:6px}
        .login .admin-form-field label{color:#2c4537;font-size:11px;font-weight:600;letter-spacing:0}
        .login .admin-form-field input{height:42px;border:1px solid #d7ddd2;border-radius:6px;background:#fff;padding:0 16px;color:#1c3628;font-size:12px;box-shadow:0 2px 6px #20392805}
        .login .admin-form-field input:focus{outline:2px solid #a5bda7;outline-offset:1px;border-color:#497359}
        .login .admin-form-field input::placeholder{color:#9da89f}
        .login .admin-form-field input[aria-invalid=true]{border-color:#a9463b}
        .login .admin-form-field p{font-size:12px}
        .password-control{position:relative}
        .login .password-control input{padding-right:48px}
        .password-toggle{position:absolute;top:0;right:2px;bottom:0;display:grid;place-items:center;width:42px;padding:0;border:0;border-radius:5px;background:transparent;color:#497359;cursor:pointer}
        .password-toggle:hover{color:#143c29}
        .password-toggle:focus-visible{outline:2px solid #497359;outline-offset:-3px}
        .password-toggle[hidden],.password-toggle [hidden]{display:none}
        .login form>button{display:flex;align-items:center;justify-content:space-between;width:100%;min-height:44px;margin-top:6px;padding:0 18px;border:1px solid #204a36;border-radius:6px;background:#204a36;color:#fff;font-size:12px;font-weight:600;letter-spacing:0;cursor:pointer;transition:background .2s,transform .2s}
        .login form>button:hover{background:#143c29;transform:translateY(-1px)}
        .login form>button:focus-visible{outline:3px solid #b4935e;outline-offset:3px}
        .arrow{font-size:21px;font-weight:400;line-height:1}
        .after{display:flex;gap:11px;margin:20px 0 0;padding-top:16px;border-top:1px solid #dfe4d9;color:#748178;font-size:11px;line-height:1.45}
        .after svg{flex:none;margin-top:2px;color:#66826c}
        .workspace-foot{display:flex;justify-content:space-between;gap:14px;color:#9aa49b;font-size:10px}
        .workspace-foot span:last-child{color:#738578}
        @media(max-width:900px){.shell{grid-template-columns:minmax(0,1fr)}.story{min-height:340px;padding:30px}.story-copy{padding:40px 0 90px}.story h1{font-size:clamp(28px,4vw,36px);max-width:500px}.story-copy p{margin-top:14px}.art{left:auto;width:70%;height:260px;bottom:30px;opacity:.7}.story-foot{display:none}.workspace{min-height:560px;padding:30px clamp(24px,7vw,80px)}}
        @media(max-width:550px){.story{min-height:220px;padding:24px}.story-copy{padding:28px 0 12px}.story h1{font-size:28px;max-width:330px}.story-copy p{display:none}.eyebrow{margin-bottom:15px}.art{width:67%;height:160px;bottom:0;opacity:.47}.workspace{min-height:calc(100vh - 220px);padding:24px}.topline{font-size:9px}.login{margin:36px auto}.login h2{font-size:26px}.login-intro{margin-bottom:22px}.workspace-foot{flex-wrap:wrap}}
        @media(prefers-reduced-motion:reduce){.login form>button{transition:none}}
        .art{overflow:visible;clip-path:inset(-240px 0 0 0)}
        .sky,.water{position:absolute;z-index:0;left:0;right:0;overflow:hidden;pointer-events:none}
        .sky{top:0;bottom:0;-webkit-mask-image:linear-gradient(90deg,#0005,#000 72%);mask-image:linear-gradient(90deg,#0005,#000 72%)}
        .cloud{position:absolute;left:0;top:var(--top);width:100%;opacity:var(--fade);animation:cloud-drift var(--time) linear var(--delay) infinite;will-change:transform}
        .cloud svg{display:block;overflow:visible;width:var(--size);fill:#ffe9c7}
        .water{bottom:0;height:108px}
        .wave{position:absolute;left:0;bottom:-8px;width:200%;height:100%;animation:wave-flow var(--time) linear infinite;will-change:transform}
        .wave--reverse{animation-direction:reverse}
        .story-foot{top:30px;border-top-color:transparent}
        .art :is(.sun-halo,.tree,.canopy,.leaves,.grass,.leaf,.smoke,.bird,.wing,.firefly){transform-box:fill-box}
        .sun-halo{transform-origin:center;animation:sun-glow 7s ease-in-out infinite alternate}
        .hill{animation:hill-sway 16s ease-in-out infinite alternate}
        .hill--near{animation-duration:12s;animation-direction:alternate-reverse}
        .tree,.canopy,.leaves,.grass{transform-origin:50% 100%}
        .tree{animation:tree-gust 7s ease-in-out var(--delay,0s) infinite}
        .canopy{animation:canopy-bend 7s ease-in-out calc(var(--delay,0s) + .25s) infinite}
        .leaves{animation:leaves-flutter 1.3s ease-in-out var(--delay,0s) infinite alternate}
        .grass{animation:grass-bend 3.5s ease-in-out var(--delay,0s) infinite}
        .leaf{opacity:0;transform-origin:center;animation:leaf-blow var(--time) linear var(--delay) infinite}
        .smoke{transform-origin:center;opacity:0;animation:smoke-rise 7s ease-out var(--delay,0s) infinite}
        .lamp{animation:lamp-glow 4s ease-in-out infinite alternate}
        .flock{animation:flock-fly 38s linear -9s infinite}
        .wing{transform-origin:center;animation:wing-flap .7s ease-in-out var(--delay,0s) infinite alternate}
        .firefly{opacity:0;animation:firefly-float 6s ease-in-out var(--delay,0s) infinite}
        @keyframes cloud-drift{from{transform:translateX(-36%)}to{transform:translateX(102%)}}
        @keyframes wave-flow{to{transform:translateX(-50%)}}
        @keyframes sun-glow{from{transform:scale(.88);opacity:.55}to{transform:scale(1.16);opacity:1}}
        @keyframes hill-sway{from{transform:translateX(-24px)}to{transform:translateX(24px)}}
        @keyframes tree-gust{0%,100%{transform:rotate(-1deg)}18%{transform:rotate(4.5deg)}30%{transform:rotate(2.6deg)}42%{transform:rotate(5.5deg)}62%{transform:rotate(-.6deg)}78%{transform:rotate(2deg)}}
        @keyframes canopy-bend{0%,100%{transform:rotate(-1deg) skewX(2deg)}18%{transform:rotate(5deg) skewX(-9deg)}30%{transform:rotate(2deg) skewX(-4deg)}42%{transform:rotate(7deg) skewX(-13deg)}62%{transform:rotate(-2deg) skewX(3deg)}78%{transform:rotate(2deg) skewX(-4deg)}}
        @keyframes leaves-flutter{from{transform:skewX(3deg) scaleY(.97)}to{transform:skewX(-6deg) scaleY(1.03)}}
        @keyframes grass-bend{0%,100%{transform:skewX(4deg)}35%{transform:skewX(-24deg)}55%{transform:skewX(-10deg)}72%{transform:skewX(-20deg)}}
        @keyframes leaf-blow{0%{opacity:0;transform:translate(0,0) rotate(0)}8%{opacity:.9}35%{transform:translate(90px,-22px) rotate(200deg)}60%{transform:translate(170px,24px) rotate(380deg)}88%{opacity:.8}100%{opacity:0;transform:translate(300px,64px) rotate(720deg)}}
        @keyframes smoke-rise{0%{opacity:0;transform:translate(0,0) scale(.5)}18%{opacity:.5}100%{opacity:0;transform:translate(38px,-88px) scale(2.6)}}
        @keyframes lamp-glow{from{opacity:.35}to{opacity:.95}}
        @keyframes flock-fly{0%{opacity:0;transform:translate(470px,90px)}12%{opacity:.75}100%{opacity:.75;transform:translate(1060px,-190px)}}
        @keyframes wing-flap{from{transform:scaleY(1)}to{transform:scaleY(.25)}}
        @keyframes firefly-float{0%,100%{opacity:0;transform:translate(0,0)}30%{opacity:.95}65%{opacity:.5}90%{opacity:0;transform:translate(18px,-46px)}}
        @media(max-width:900px){.water{height:46px}}
        @media(max-width:550px){.water{height:26px}.firefly{display:none}}
        @media(prefers-reduced-motion:reduce){.story *{animation:none!important}.cloud{transform:translateX(var(--rest))}.flock{display:none}}
    </style>
<x-admin.theme-head />
</head>
<body class="admin-ui admin-login">
    <main class="shell">
        <section class="story" aria-label="SETU introduction">
            <x-brand />
            <div class="story-copy">
                <div class="eyebrow">A living landscape</div>
                <h1>Every village has <em>a story</em> worth sharing.</h1>
                <p>Manage the people, places and experiences that bring rural journeys to life.</p>
            </div>
            <div class="sky" aria-hidden="true">
                @foreach ([['7%', '30%', '.2', '95s', '-62s', '58%'], ['27%', '21%', '.15', '72s', '-20s', '12%'], ['37%', '25%', '.24', '84s', '-70s', '74%'], ['17%', '14%', '.13', '120s', '-52s', '34%']] as [$top, $size, $fade, $time, $delay, $rest])
                    <div class="cloud" style="--top:{{ $top }};--size:{{ $size }};--fade:{{ $fade }};--time:{{ $time }};--delay:{{ $delay }};--rest:{{ $rest }}"><svg viewBox="0 0 260 92"><path d="M36 90a30 30 0 0 1-4-60 46 46 0 0 1 82-12 38 38 0 0 1 60 14 30 30 0 0 1 44 16 21 21 0 0 1 6 42Z"/></svg></div>
                @endforeach
            </div>
            <svg class="art" viewBox="0 0 900 400" preserveAspectRatio="xMidYMax slice" aria-hidden="true">
                <defs><pattern id="grain" width="34" height="34" patternUnits="userSpaceOnUse"><circle cx="3" cy="4" r="1" fill="#e2c492" opacity=".35"/></pattern><radialGradient id="sun-glow"><stop offset=".3" stop-color="#ffd58c" stop-opacity=".6"/><stop offset="1" stop-color="#ffd58c" stop-opacity="0"/></radialGradient></defs>
                <circle class="sun-halo" cx="680" cy="65" r="135" fill="url(#sun-glow)"/>
                <circle cx="680" cy="65" r="51" fill="#e8c186"/>
                <g class="flock" fill="none" stroke="#ffe9c7" stroke-width="2.5" stroke-linecap="round" opacity=".75"><path class="wing" d="M0 60q9-11 17 0q8-11 17 0"/><path class="wing" style="--delay:-.3s" d="M44 40q8-10 15 0q7-10 15 0"/><path class="wing" style="--delay:-.5s" d="M50 78q7-9 13 0q6-9 13 0"/></g>
                <path class="hill" d="M-40 208L0 190Q160 118 305 181T600 170T900 175L940 196V400H-40Z" fill="#295b49"/>
                <path class="hill hill--near" d="M-40 248L0 237Q206 183 401 238T900 218L940 206V400H-40Z" fill="#347057"/>
                <path d="M0 304Q150 257 300 301T600 294T900 277V400H0Z" fill="#4a8260"/>
                <path d="M320 400Q452 305 580 291Q685 279 900 320V400Z" fill="#b9a076" opacity=".85"/>
                <path d="M360 400Q482 326 591 307Q718 288 900 345" fill="none" stroke="#d8bd8a" stroke-width="4" opacity=".75"/>
                <g fill="#173e34"><g class="tree"><path d="M67 274h14v103H67z"/><g class="canopy"><path d="M42 280q34-90 64 0Z"/><path class="leaves" d="M52 277q24-62 44 0Z" fill="#23574a"/></g></g><g class="tree" style="--delay:-6.2s"><path d="M780 233h12v114h-12z"/><g class="canopy"><path d="M751 246q34-103 72 0Z"/><path class="leaves" d="M762 243q25-72 50 0Z" fill="#23574a"/></g></g><g class="tree" style="--delay:-5.8s"><path d="M842 260h9v89h-9z"/><g class="canopy"><path d="M824 267q22-64 45 0Z"/><path class="leaves" d="M831 265q15-44 31 0Z" fill="#23574a"/></g></g></g>
                <g fill="#f6e3c5"><circle class="smoke" cx="334" cy="190" r="8"/><circle class="smoke" style="--delay:-2.3s" cx="334" cy="190" r="8"/><circle class="smoke" style="--delay:-4.6s" cx="334" cy="190" r="8"/></g><g transform="translate(158 211)"><path d="M167-16h18v40h-18z" fill="#7b4839"/><path d="M0 53 68 5h122l53 48Z" fill="#c88d66"/><path d="M15 52h214v124H15Z" fill="#e3c38c"/><path d="M26 59h192v112H26Z" fill="#d6ad79"/><path d="M0 53h243" stroke="#7b4839" stroke-width="8"/><path d="M69 6h121l51 45H5Z" fill="#ad6950"/><path d="M35 31h173M22 44h202" stroke="#e4a780" stroke-width="3" opacity=".6"/><rect x="89" y="98" width="45" height="78" fill="#533c30"/><rect x="157" y="92" width="44" height="40" fill="#2e655a" stroke="#e9d09b" stroke-width="7"/><rect class="lamp" x="160" y="95" width="38" height="34" fill="#ffcf73"/><path d="M179 92v40m-22-20h44" stroke="#e9d09b" stroke-width="3"/></g>
                <g transform="translate(536 249)"><path d="M0 36 45 0h96l42 36Z" fill="#b37255"/><path d="M9 36h166v99H9Z" fill="#d2a574"/><path d="M0 36h183" stroke="#694233" stroke-width="6"/><rect x="56" y="71" width="36" height="64" fill="#5d4230"/><rect x="114" y="62" width="32" height="28" fill="#3a6c5b" stroke="#e5c894" stroke-width="5"/><rect class="lamp" style="animation-delay:-2s" x="116" y="64" width="28" height="24" fill="#ffcf73"/></g>
                <path d="M0 380Q160 363 276 390T570 382T900 370V400H0Z" fill="#255841"/>
                <rect width="900" height="400" fill="url(#grain)"/>
                <g fill="none" stroke="#5d9a6c" stroke-width="2.4" stroke-linecap="round">
                    @foreach ([[22, 378, 0], [112, 378, .3], [508, 384, 1.1], [716, 372, 1.6], [768, 368, 1.8], [868, 370, 2.1]] as [$x, $y, $delay])
                        <path class="grass" style="--delay:-{{ 3.5 - $delay }}s" d="M{{ $x }} {{ $y }}q-1-10-5-15m9 15q0-13 1-20m4 20q1-10 6-14"/>
                    @endforeach
                </g>
                @foreach ([[80, 235, '9s', '-1s', '#7fae6a'], [92, 255, '11s', '-6s', '#d9a45b'], [60, 250, '13s', '-9s', '#7fae6a'], [640, 215, '10s', '-3s', '#d9a45b'], [785, 190, '9s', '-5s', '#7fae6a'], [800, 220, '12s', '-10s', '#d9a45b']] as [$x, $y, $time, $delay, $colour])
                    <path class="leaf" style="--time:{{ $time }};--delay:{{ $delay }}" d="M{{ $x }} {{ $y }}q6-7 13 0q-7 6-13 0Z" fill="{{ $colour }}"/>
                @endforeach
                <g fill="#ffe08a">
                    @foreach ([[130, 350, 0], [210, 392, 2.1], [430, 340, 4.2], [505, 365, 1.2], [720, 368, 3.3], [812, 350, 5.1], [880, 372, 2.7]] as [$x, $y, $delay])
                        <circle class="firefly" style="--delay:-{{ $delay }}s" cx="{{ $x }}" cy="{{ $y }}" r="2.6"/>
                    @endforeach
                </g>
            </svg>
            <div class="water" aria-hidden="true">
                <svg class="wave wave--reverse" style="--time:26s" viewBox="0 0 1200 100" preserveAspectRatio="none"><path d="M0 18Q75 2 150 18T300 18T450 18T600 18T750 18T900 18T1050 18T1200 18V100H0Z" fill="#5f9c93"/></svg>
                <svg class="wave" style="--time:19s" viewBox="0 0 1200 100" preserveAspectRatio="none"><path d="M0 30Q50 16 100 30T200 30T300 30T400 30T500 30T600 30T700 30T800 30T900 30T1000 30T1100 30T1200 30V100H0Z" fill="#2f726e" opacity=".9"/></svg>
                <svg class="wave" style="--time:13s" viewBox="0 0 1200 100" preserveAspectRatio="none"><path d="M0 44Q75 30 150 44T300 44T450 44T600 44T750 44T900 44T1050 44T1200 44V100H0Z" fill="#174b4b"/></svg>
            </div>
            <div class="story-foot"><span>ROOTED IN PLACE. OPEN TO THE WORLD.</span><strong>{{ config('app.name') }} / 01</strong></div>
        </section>
        <section class="workspace" aria-labelledby="login-title">
            <div class="topline"><span>Administration portal</span><span class="status">Secure access</span></div>
            <div class="login">
                <div class="access-label">Super Admin</div>
                <h2 id="login-title">Welcome back.</h2>
                <p class="login-intro">Sign in to manage your SETU community network.</p>
                <x-admin.flash />
                <form method="post" action="{{ route('admin.login.store') }}">
                    @csrf
                    <x-admin.form-field name="email" label="Email address" type="email" id="email" autocomplete="username" placeholder="you@organization.com" required />
                    <div class="admin-form-field">
                        <label for="password">Password</label>
                        <div class="password-control">
                            <input id="password" name="password" type="password" autocomplete="current-password" placeholder="Enter your password" required aria-invalid="{{ $errors->has('password') ? 'true' : 'false' }}" @if ($errors->has('password')) aria-describedby="password-error" @endif>
                            <button class="password-toggle" id="password-toggle" type="button" aria-label="Show password" aria-controls="password" aria-pressed="false" title="Show password" hidden>
                                <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
                                    <path d="M2 12s3.5-7 10-7 10 7 10 7-3.5 7-10 7S2 12 2 12Z" />
                                    <circle cx="12" cy="12" r="3" />
                                    <path id="password-eye-slash" d="m3 3 18 18" hidden />
                                </svg>
                            </button>
                        </div>
                        @error('password')<p id="password-error" role="alert">{{ $message }}</p>@enderror
                    </div>
                    <button type="submit"><span>Continue to dashboard</span><span class="arrow" aria-hidden="true">↗</span></button>
                </form>
                <p class="after"><svg width="17" height="19" viewBox="0 0 17 19" fill="none" aria-hidden="true"><path d="M8.5 1.5 15 4v4.7c0 4.1-2.5 6.7-6.5 8.8C4.5 15.4 2 12.8 2 8.7V4l6.5-2.5Z" stroke="currentColor" stroke-width="1.5"/><path d="m5.8 9.1 1.8 1.8 3.6-4" stroke="currentColor" stroke-width="1.5"/></svg><span>Authorized access only. A verification code follows password confirmation.</span></p>
            </div>
            <div class="workspace-foot"><span>© {{ date('Y') }} {{ config('app.name') }}</span><span>{{ config('app.tagline') }}</span></div>
        </section>
    </main>
    <script>
        const passwordInput = document.getElementById('password');
        const passwordToggle = document.getElementById('password-toggle');
        const passwordEyeSlash = document.getElementById('password-eye-slash');
        passwordToggle.hidden = false;
        passwordToggle.addEventListener('click', () => {
            const isVisible = passwordInput.type === 'password';
            passwordInput.type = isVisible ? 'text' : 'password';
            const label = isVisible ? 'Hide password' : 'Show password';
            passwordToggle.setAttribute('aria-label', label);
            passwordToggle.setAttribute('aria-pressed', String(isVisible));
            passwordToggle.title = label;
            passwordEyeSlash.toggleAttribute('hidden', !isVisible);
        });
    </script>
</body>
</html>
