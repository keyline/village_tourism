<!doctype html>
<html lang="en">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="theme-color" content="#183c31">
    <title>Dashboard | Village Tourism</title>
    <style>
        :root { font-family: Arial, Helvetica, sans-serif; color: #24382f; background: #f5f6f2; }
        * { box-sizing: border-box; }
        body { margin: 0; }
        button, a { -webkit-tap-highlight-color: transparent; }
        button { font: inherit; }
        a { color: inherit; }
        .icon { width: 20px; height: 20px; flex: none; stroke: currentColor; stroke-width: 1.8; fill: none; stroke-linecap: round; stroke-linejoin: round; }
        .shell { min-height: 100vh; display: grid; grid-template-columns: 252px minmax(0, 1fr); }
        .sidebar { position: sticky; top: 0; align-self: start; height: 100vh; display: flex; flex-direction: column; padding: 29px 17px 20px; background: #183c31; color: #eaf0e8; }
        .brand { display: flex; align-items: center; gap: 11px; padding: 0 13px; text-decoration: none; }
        .brand-mark { width: 39px; height: 39px; display: grid; place-items: center; border-radius: 12px; background: #d7b867; color: #183c31; }
        .brand-mark .icon { width: 24px; height: 24px; }
        .brand-name { display: block; font-size: 16px; font-weight: 800; letter-spacing: -.045em; line-height: 1.05; }
        .brand-sub { display: block; margin-top: 4px; color: #bad0bf; font-size: 10px; font-weight: 700; letter-spacing: .18em; text-transform: uppercase; }
        .nav-label { margin: 48px 15px 13px; color: #93b19d; font-size: 10px; font-weight: 800; letter-spacing: .17em; text-transform: uppercase; }
        .nav-list { display: grid; gap: 4px; }
        .nav-item { min-height: 43px; display: flex; align-items: center; gap: 12px; padding: 0 14px; border-radius: 10px; color: #c6d5cb; font-size: 13px; font-weight: 600; text-decoration: none; }
        .nav-item.active { background: #315b48; color: #fff; }
        .nav-item:not(.active) { opacity: .78; }
        .nav-item .tag { margin-left: auto; color: #a8c0aa; font-size: 10px; font-weight: 500; }
        .sidebar-bottom { margin-top: auto; padding: 17px 10px 0; border-top: 1px solid #ffffff24; }
        .admin-chip { display: flex; align-items: center; gap: 10px; min-width: 0; }
        .avatar { width: 36px; height: 36px; flex: none; display: grid; place-items: center; border-radius: 11px; background: #d9e8cf; color: #2f5b3f; font-size: 12px; font-weight: 800; }
        .admin-chip strong { display: block; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; font-size: 12px; }
        .admin-chip small { display: block; margin-top: 3px; color: #a9c2af; font-size: 10px; }
        .workspace { min-width: 0; }
        .topbar { height: 79px; display: flex; justify-content: space-between; align-items: center; gap: 16px; padding: 0 clamp(22px, 4vw, 57px); border-bottom: 1px solid #e7ebe4; background: #fff; }
        .breadcrumb { display: flex; align-items: center; gap: 9px; color: #819187; font-size: 12px; }
        .breadcrumb strong { color: #315440; font-weight: 700; }
        .top-actions { display: flex; align-items: center; gap: 15px; }
        .secure-pill { display: inline-flex; align-items: center; gap: 7px; padding: 8px 11px; border-radius: 999px; background: #edf5ea; color: #3f7953; font-size: 11px; font-weight: 700; }
        .secure-pill .icon { width: 15px; height: 15px; }
        .logout { display: inline-flex; align-items: center; gap: 8px; padding: 9px 12px; border: 1px solid #e3e9e0; border-radius: 9px; background: #fff; color: #365342; font-size: 12px; font-weight: 700; cursor: pointer; }
        .logout:hover, .logout:focus-visible { border-color: #668d72; background: #f3f8f0; }
        .logout .icon { width: 16px; height: 16px; }
        .mobile-nav { display: none; }
        .mobile-brand { display: none; }
        .content { max-width: 1560px; margin: 0 auto; padding: 35px clamp(22px, 4vw, 57px) 32px; }
        .page-heading { display: flex; align-items: end; justify-content: space-between; gap: 18px; margin-bottom: 25px; }
        .eyebrow { margin: 0 0 7px; color: #698272; font-size: 10px; font-weight: 800; letter-spacing: .2em; text-transform: uppercase; }
        h1 { margin: 0; color: #1c3b2b; font-size: clamp(27px, 3vw, 35px); letter-spacing: -.055em; line-height: 1.15; }
        .page-heading p:last-child { margin: 8px 0 0; color: #78877d; font-size: 13px; line-height: 1.5; }
        .date-chip { flex: none; padding: 10px 13px; border: 1px solid #e4e9df; border-radius: 10px; background: #fff; color: #657a68; font-size: 11px; font-weight: 700; }
        .hero { position: relative; min-height: 208px; display: grid; grid-template-columns: minmax(0, 1fr) 295px; align-items: center; overflow: hidden; border-radius: 18px; background: linear-gradient(105deg, #1d513b, #204632); color: #fff; box-shadow: 0 16px 35px #21463215; }
        .hero::before { content: ''; position: absolute; width: 400px; height: 400px; right: 8%; top: -270px; border: 1px solid #ffffff20; border-radius: 50%; box-shadow: 0 0 0 55px #ffffff08, 0 0 0 110px #ffffff05; }
        .hero-copy { position: relative; z-index: 1; padding: 30px clamp(24px, 3vw, 42px); }
        .hero-kicker { display: inline-flex; align-items: center; gap: 7px; color: #d9e9c8; font-size: 10px; font-weight: 800; letter-spacing: .14em; text-transform: uppercase; }
        .hero-kicker::before { content: ''; width: 7px; height: 7px; border-radius: 50%; background: #dfbd64; }
        .hero h2 { max-width: 520px; margin: 13px 0 10px; font-size: clamp(22px, 2.6vw, 31px); letter-spacing: -.045em; line-height: 1.2; }
        .hero p { max-width: 530px; margin: 0; color: #d1e1d2; font-size: 12px; line-height: 1.65; }
        .hero-link { display: inline-flex; align-items: center; gap: 8px; margin-top: 22px; padding: 10px 14px; border-radius: 8px; background: #d9b963; color: #233a2a; font-size: 11px; font-weight: 800; text-decoration: none; }
        .hero-link:hover, .hero-link:focus-visible { background: #efcf77; }
        .hero-link .icon { width: 15px; height: 15px; }
        .hero-art { align-self: end; width: 100%; height: 185px; margin-bottom: -1px; }
        .section-title { display: flex; justify-content: space-between; align-items: end; gap: 12px; margin: 32px 0 16px; }
        .section-title h2 { margin: 0; font-size: 18px; letter-spacing: -.035em; }
        .section-title p { margin: 0; color: #88968c; font-size: 11px; }
        .metrics { display: grid; grid-template-columns: repeat(4, minmax(0, 1fr)); gap: 15px; }
        .metric { min-height: 148px; padding: 19px; border: 1px solid #e7ebe3; border-radius: 14px; background: #fff; box-shadow: 0 5px 18px #193d2610; }
        .metric-top { display: flex; align-items: start; justify-content: space-between; gap: 10px; }
        .metric-icon { width: 36px; height: 36px; display: grid; place-items: center; border-radius: 10px; background: #eff5ec; color: #4e7856; }
        .metric:nth-child(2) .metric-icon { background: #fbf3e3; color: #aa7e2f; }
        .metric:nth-child(3) .metric-icon { background: #eaf0f6; color: #52728c; }
        .metric:nth-child(4) .metric-icon { background: #f4eff4; color: #866a89; }
        .metric-icon .icon { width: 19px; height: 19px; }
        .metric-value { margin: 15px 0 4px; color: #233e2c; font-size: 27px; font-weight: 800; line-height: 1; }
        .metric-label { margin: 0; color: #566b5b; font-size: 12px; font-weight: 700; }
        .metric-note { margin: 8px 0 0; color: #9ba79d; font-size: 10px; }
        .panels { display: grid; grid-template-columns: minmax(0, 1.35fr) minmax(270px, .85fr); gap: 16px; margin-top: 21px; }
        .panel { min-width: 0; border: 1px solid #e7ebe3; border-radius: 14px; background: #fff; box-shadow: 0 5px 18px #193d2610; }
        .panel-header { display: flex; align-items: start; justify-content: space-between; gap: 12px; padding: 22px 23px 0; }
        .panel-header h2 { margin: 0; font-size: 16px; letter-spacing: -.025em; }
        .panel-header p { margin: 6px 0 0; color: #94a098; font-size: 11px; line-height: 1.5; }
        .panel-badge { flex: none; padding: 6px 9px; border-radius: 7px; background: #f3f5f1; color: #87958b; font-size: 10px; font-weight: 700; }
        .empty-state { display: grid; justify-items: center; align-content: center; min-height: 215px; padding: 20px 24px 29px; text-align: center; }
        .empty-state-icon { width: 64px; height: 64px; display: grid; place-items: center; border-radius: 18px; background: #f2f6ee; color: #6a916e; }
        .empty-state-icon .icon { width: 30px; height: 30px; }
        .empty-state h3 { margin: 14px 0 6px; font-size: 13px; }
        .empty-state p { max-width: 330px; margin: 0; color: #8d9b90; font-size: 11px; line-height: 1.6; }
        .readiness { display: grid; gap: 0; padding: 14px 23px 19px; }
        .readiness-row { display: flex; align-items: center; gap: 10px; padding: 13px 0; border-bottom: 1px solid #eef1eb; }
        .readiness-row:last-child { border-bottom: 0; }
        .status-dot { width: 8px; height: 8px; flex: none; border-radius: 50%; background: #d0d9cf; }
        .status-dot.ready { background: #6ea46f; box-shadow: 0 0 0 4px #e9f4e6; }
        .readiness-row span:nth-child(2) { flex: 1; font-size: 11px; font-weight: 700; }
        .readiness-row small { color: #9aa59c; font-size: 10px; }
        .readiness-row .ready-text { color: #4f865c; }
        .modules { display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 14px; }
        .module { display: flex; gap: 12px; min-height: 96px; padding: 17px; border: 1px solid #e7ebe3; border-radius: 13px; background: #fff; }
        .module-icon { width: 35px; height: 35px; flex: none; display: grid; place-items: center; border-radius: 10px; background: #f0f4ec; color: #5b8060; }
        .module-icon .icon { width: 18px; height: 18px; }
        .module h3 { margin: 2px 0 5px; font-size: 12px; }
        .module p { margin: 0; color: #99a69c; font-size: 10px; line-height: 1.5; }
        .footer { display: flex; justify-content: space-between; gap: 10px; padding-top: 28px; color: #98a39a; font-size: 10px; }
        :focus-visible { outline: 3px solid #d7b867; outline-offset: 3px; }
        @media (max-width: 1160px) { .metrics { grid-template-columns: repeat(2, minmax(0, 1fr)); } .modules { grid-template-columns: repeat(2, minmax(0, 1fr)); } }
        @media (max-width: 950px) { .shell { display: block; } .sidebar { display: none; } .topbar { height: 68px; } .mobile-nav { position: relative; display: block; } .mobile-nav summary { display: grid; place-items: center; width: 38px; height: 38px; border: 1px solid #e3e9e0; border-radius: 9px; cursor: pointer; list-style: none; } .mobile-nav summary::-webkit-details-marker { display: none; } .mobile-nav[open] .mobile-menu { position: absolute; z-index: 5; top: 47px; left: 0; width: min(270px, calc(100vw - 44px)); padding: 12px; border: 1px solid #e4e9e1; border-radius: 12px; background: #fff; box-shadow: 0 18px 40px #193d2630; } .mobile-menu .nav-item { color: #47644e; } .mobile-menu .nav-item.active { color: #fff; } .mobile-menu .nav-item .tag { color: #9bab9d; } .mobile-brand { display: flex; align-items: center; gap: 9px; margin-right: auto; color: #214b36; font-size: 14px; font-weight: 800; letter-spacing: -.045em; } .mobile-brand .brand-mark { width: 32px; height: 32px; border-radius: 9px; } .mobile-brand .brand-mark .icon { width: 20px; height: 20px; } }
        @media (max-width: 700px) { .hero { grid-template-columns: 1fr; } .hero-art { display: none; } .panels { grid-template-columns: 1fr; } .date-chip, .secure-pill { display: none; } .page-heading { align-items: start; } }
        @media (max-width: 540px) { .content { padding: 27px 18px 24px; } .topbar { padding: 0 18px; } .topbar .breadcrumb { display: none; } .hero-copy { padding: 27px 23px; } .metrics, .modules { grid-template-columns: 1fr; } .metric { min-height: 126px; } .section-title { align-items: start; flex-direction: column; gap: 5px; } .logout span { display: none; } .logout { padding: 9px; } .footer { flex-direction: column; } }
    </style>
</head>
<body>
    <svg xmlns="http://www.w3.org/2000/svg" style="position:absolute;width:0;height:0;overflow:hidden" aria-hidden="true">
        <symbol id="i-home" viewBox="0 0 24 24"><path d="m3 10 9-7 9 7v10a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1V10Z"/><path d="M9 21v-7h6v7"/></symbol>
        <symbol id="i-grid" viewBox="0 0 24 24"><rect x="3" y="3" width="7" height="7" rx="1"/><rect x="14" y="3" width="7" height="7" rx="1"/><rect x="3" y="14" width="7" height="7" rx="1"/><rect x="14" y="14" width="7" height="7" rx="1"/></symbol>
        <symbol id="i-map" viewBox="0 0 24 24"><path d="m3 5 6-2 6 2 6-2v16l-6 2-6-2-6 2V5ZM9 3v16M15 5v16"/></symbol>
        <symbol id="i-layers" viewBox="0 0 24 24"><path d="m12 3 9 5-9 5-9-5 9-5ZM3 12l9 5 9-5M3 16l9 5 9-5"/></symbol>
        <symbol id="i-users" viewBox="0 0 24 24"><circle cx="9" cy="8" r="3"/><path d="M3 20v-2a6 6 0 0 1 12 0v2H3ZM17 5a3 3 0 0 1 0 6M17 14a5 5 0 0 1 4 5v1h-3"/></symbol>
        <symbol id="i-list" viewBox="0 0 24 24"><rect x="4" y="3" width="16" height="18" rx="2"/><path d="M8 8h8M8 12h8M8 16h5"/></symbol>
        <symbol id="i-megaphone" viewBox="0 0 24 24"><path d="M4 10v4h4l11 5V5L8 10H4ZM8 14l2 6h3"/></symbol>
        <symbol id="i-chart" viewBox="0 0 24 24"><path d="M4 20V4M4 20h16M8 16l4-5 3 2 5-7"/></symbol>
        <symbol id="i-menu" viewBox="0 0 24 24"><path d="M4 7h16M4 12h16M4 17h16"/></symbol>
        <symbol id="i-arrow" viewBox="0 0 24 24"><path d="M5 12h14M13 6l6 6-6 6"/></symbol>
        <symbol id="i-shield" viewBox="0 0 24 24"><path d="m12 2 8 4v6c0 5-3.5 8-8 10-4.5-2-8-5-8-10V6l8-4Z"/><path d="m9 12 2 2 4-4"/></symbol>
        <symbol id="i-logout" viewBox="0 0 24 24"><path d="M9 4H5a2 2 0 0 0-2 2v12a2 2 0 0 0 2 2h4M14 8l4 4-4 4M8 12h10"/></symbol>
    </svg>
    <div class="shell">
        <aside class="sidebar" aria-label="Main navigation">
            <a class="brand" href="{{ route('home') }}">
                <span class="brand-mark"><svg class="icon" aria-hidden="true"><use href="#i-home"/></svg></span>
                <span><span class="brand-name">village tourism</span><span class="brand-sub">Super Admin</span></span>
            </a>
            <p class="nav-label">Workspace</p>
            <nav class="nav-list" aria-label="Admin sections">
                <a class="nav-item active" href="{{ route('home') }}" aria-current="page"><svg class="icon" aria-hidden="true"><use href="#i-grid"/></svg>Dashboard</a>
                <span class="nav-item"><svg class="icon" aria-hidden="true"><use href="#i-map"/></svg>Villages<span class="tag">Soon</span></span>
                <span class="nav-item"><svg class="icon" aria-hidden="true"><use href="#i-layers"/></svg>Categories<span class="tag">Soon</span></span>
                <span class="nav-item"><svg class="icon" aria-hidden="true"><use href="#i-users"/></svg>Villagers<span class="tag">Soon</span></span>
                <span class="nav-item"><svg class="icon" aria-hidden="true"><use href="#i-list"/></svg>Listings<span class="tag">Soon</span></span>
                <span class="nav-item"><svg class="icon" aria-hidden="true"><use href="#i-megaphone"/></svg>Announcements<span class="tag">Soon</span></span>
                <span class="nav-item"><svg class="icon" aria-hidden="true"><use href="#i-chart"/></svg>Reports<span class="tag">Soon</span></span>
            </nav>
            <div class="sidebar-bottom"><div class="admin-chip"><span class="avatar">SA</span><span><strong>{{ $admin->name }}</strong><small>Super Admin account</small></span></div></div>
        </aside>
        <div class="workspace">
            <header class="topbar">
                <details class="mobile-nav">
                    <summary aria-label="Open navigation"><svg class="icon" aria-hidden="true"><use href="#i-menu"/></svg></summary>
                    <nav class="mobile-menu nav-list" aria-label="Mobile admin sections">
                        <a class="nav-item active" href="{{ route('home') }}" aria-current="page"><svg class="icon" aria-hidden="true"><use href="#i-grid"/></svg>Dashboard</a>
                        <span class="nav-item"><svg class="icon" aria-hidden="true"><use href="#i-map"/></svg>Villages<span class="tag">Soon</span></span>
                        <span class="nav-item"><svg class="icon" aria-hidden="true"><use href="#i-layers"/></svg>Categories<span class="tag">Soon</span></span>
                        <span class="nav-item"><svg class="icon" aria-hidden="true"><use href="#i-users"/></svg>Villagers<span class="tag">Soon</span></span>
                        <span class="nav-item"><svg class="icon" aria-hidden="true"><use href="#i-list"/></svg>Listings<span class="tag">Soon</span></span>
                        <span class="nav-item"><svg class="icon" aria-hidden="true"><use href="#i-megaphone"/></svg>Announcements<span class="tag">Soon</span></span>
                        <span class="nav-item"><svg class="icon" aria-hidden="true"><use href="#i-chart"/></svg>Reports<span class="tag">Soon</span></span>
                    </nav>
                </details>
                <div class="mobile-brand"><span class="brand-mark"><svg class="icon" aria-hidden="true"><use href="#i-home"/></svg></span>village tourism</div>
                <div class="breadcrumb"><span>Workspace</span><span aria-hidden="true">/</span><strong>Dashboard</strong></div>
                <div class="top-actions">
                    <span class="secure-pill"><svg class="icon" aria-hidden="true"><use href="#i-shield"/></svg>Secure session</span>
                    <x-admin.confirm-dialog :action="route('admin.logout')" title="Log out?" message="You will need to sign in again to access the dashboard." confirm-label="Log out">
                        <x-slot:trigger><button class="logout" type="button" aria-label="Log out"><svg class="icon" aria-hidden="true"><use href="#i-logout"/></svg><span>Log out</span></button></x-slot:trigger>
                    </x-admin.confirm-dialog>
                </div>
            </header>
            <main class="content">
                <x-admin.flash />
                <div class="page-heading"><div><p class="eyebrow">Super Admin overview</p><h1>Welcome back, {{ $admin->name }}</h1><p>Manage the people, places and experiences that make village tourism possible.</p></div><span class="date-chip">Village Tourism workspace</span></div>
                <section class="hero" aria-labelledby="hero-title">
                    <div class="hero-copy"><span class="hero-kicker">Your workspace is ready</span><h2 id="hero-title">Every village story starts here.</h2><p>Your secure dashboard brings approvals, listings and community activity into one place as each module is introduced.</p><a class="hero-link" href="#modules">Explore modules <svg class="icon" aria-hidden="true"><use href="#i-arrow"/></svg></a></div>
                    <svg class="hero-art" viewBox="0 0 320 185" role="img" aria-label="Illustrated village houses and hills"><path fill="#a7be8f" d="M0 128q64-32 126 4t194-14v67H0Z"/><path fill="#799c77" d="M0 147q80-29 162 8t158-12v42H0Z"/><circle cx="257" cy="32" r="23" fill="#e7cf87"/><path d="M28 185V99l42-34 42 34v86" fill="#e2bc84"/><path d="m16 100 54-48 54 48" fill="#a96040"/><path d="M59 185v-52h23v52" fill="#755140"/><path d="M171 185v-65l40-31 41 31v65" fill="#efcc99"/><path d="m159 121 52-44 53 44" fill="#9d5d42"/><path d="M202 185v-39h20v39" fill="#78563f"/><path d="M280 185V93" stroke="#315c3c" stroke-width="9"/><circle cx="279" cy="78" r="30" fill="#4d7950"/><circle cx="299" cy="94" r="22" fill="#588358"/><path d="M0 181q89-20 164 4h156" fill="none" stroke="#d6c59a" stroke-width="8"/></svg>
                </section>
                <div class="section-title"><h2>At a glance</h2><p>Live totals appear when each module is connected.</p></div>
                <section class="metrics" aria-label="Dashboard totals">
                    <article class="metric"><div class="metric-top"><span class="metric-icon"><svg class="icon" aria-hidden="true"><use href="#i-users"/></svg></span></div><p class="metric-value">—</p><h3 class="metric-label">Pending villager approvals</h3><p class="metric-note">Awaiting registration module</p></article>
                    <article class="metric"><div class="metric-top"><span class="metric-icon"><svg class="icon" aria-hidden="true"><use href="#i-list"/></svg></span></div><p class="metric-value">—</p><h3 class="metric-label">Pending listing approvals</h3><p class="metric-note">Awaiting listings module</p></article>
                    <article class="metric"><div class="metric-top"><span class="metric-icon"><svg class="icon" aria-hidden="true"><use href="#i-map"/></svg></span></div><p class="metric-value">—</p><h3 class="metric-label">Registered villagers</h3><p class="metric-note">Awaiting villager records</p></article>
                    <article class="metric"><div class="metric-top"><span class="metric-icon"><svg class="icon" aria-hidden="true"><use href="#i-chart"/></svg></span></div><p class="metric-value">—</p><h3 class="metric-label">Registered tourists</h3><p class="metric-note">Awaiting tourist records</p></article>
                </section>
                <div class="panels">
                    <section class="panel" aria-labelledby="attention-title"><div class="panel-header"><div><h2 id="attention-title">Needs attention</h2><p>Approvals and important activity will be shown here.</p></div><span class="panel-badge">No feed yet</span></div><div class="empty-state"><span class="empty-state-icon"><svg class="icon" aria-hidden="true"><use href="#i-shield"/></svg></span><h3>Everything is set for the next step</h3><p>Review queues will appear when villager registration and listings are connected.</p></div></section>
                    <section class="panel" aria-labelledby="readiness-title"><div class="panel-header"><div><h2 id="readiness-title">Workspace readiness</h2><p>Modules are being introduced in stages.</p></div></div><div class="readiness"><div class="readiness-row"><span class="status-dot ready"></span><span>Secure admin access</span><small class="ready-text">Ready</small></div><div class="readiness-row"><span class="status-dot"></span><span>Village directory</span><small>Upcoming</small></div><div class="readiness-row"><span class="status-dot"></span><span>Villager review</span><small>Upcoming</small></div><div class="readiness-row"><span class="status-dot"></span><span>Listing review</span><small>Upcoming</small></div></div></section>
                </div>
                <div class="section-title" id="modules"><h2>Manage your workspace</h2><p>Sections will open as their tools become available.</p></div>
                <section class="modules" aria-label="Planned management sections">
                    <article class="module"><span class="module-icon"><svg class="icon" aria-hidden="true"><use href="#i-map"/></svg></span><div><h3>Villages & categories</h3><p>Organize destinations and experiences.</p></div></article>
                    <article class="module"><span class="module-icon"><svg class="icon" aria-hidden="true"><use href="#i-users"/></svg></span><div><h3>Community approvals</h3><p>Review villagers and their submissions.</p></div></article>
                    <article class="module"><span class="module-icon"><svg class="icon" aria-hidden="true"><use href="#i-chart"/></svg></span><div><h3>Reports & insights</h3><p>Understand activity as records arrive.</p></div></article>
                </section>
                <footer class="footer"><span>Village Tourism · Super Admin</span><span>For authorized administration only</span></footer>
            </main>
        </div>
    </div>
</body>
</html>
