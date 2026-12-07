<style>
        :root { --admin-page-width: 1560px; --admin-page-gutter: clamp(20px, 3vw, 40px);  color: #24382f; background: #f5f6f2; }
        * { box-sizing: border-box; }
        body { margin: 0; }
        button, a { -webkit-tap-highlight-color: transparent; }
        button { font: inherit; }
        a { color: inherit; }
        .icon { width: 20px; height: 20px; flex: none; stroke: currentColor; stroke-width: 1.8; fill: none; stroke-linecap: round; stroke-linejoin: round; }
        .shell { min-height: 100vh; display: grid; grid-template-columns: 252px minmax(0, 1fr); }
        .sidebar { position: sticky; top: 0; align-self: start; height: 100dvh; overflow-y: auto; scrollbar-width: none; display: flex; flex-direction: column; padding: 29px 17px 20px; background: #183c31; color: #eaf0e8; }
        .sidebar::-webkit-scrollbar { display: none; }
        .nav-label { margin: 48px 15px 13px; color: #93b19d; font-size: 10px; font-weight:700; letter-spacing: .17em; text-transform: uppercase; }
        .nav-list { flex-shrink: 0; display: grid; gap: 4px; }
        .nav-item { min-height: 40px; display: flex; align-items: center; gap: 12px; padding: 0 14px; border-radius: 10px; color: #c6d5cb; font-size: 12px; font-weight: 600; text-decoration: none; }
        .nav-item.active { background: #315b48; color: #fff; }
        .nav-item:not(.active) { opacity: .78; }
        .master-menu { min-width: 0; }
        .master-menu-trigger { cursor: pointer; list-style: none; }
        .master-menu-trigger::-webkit-details-marker { display: none; }
        .master-menu-trigger:focus-visible, .master-menu-links .nav-item:focus-visible { outline: 2px solid #d9b963; outline-offset: 2px; }
        .master-menu-chevron { width: 16px; height: 16px; margin-left: auto; transition: transform .2s ease; }
        .master-menu[open] .master-menu-chevron { transform: rotate(180deg); }
        .master-menu-links { display: grid; gap: 2px; margin: 5px 0 9px 17px; padding-left: 10px; border-left: 1px solid #ffffff3a; }
        .master-menu-links .nav-item { min-height: 36px; padding: 6px 10px; font-size: 11px; line-height: 1.35; }
        .nav-count { display: inline-flex; align-items: center; justify-content: center; flex-shrink: 0; min-width: 20px; height: 20px; margin-left: auto; padding: 0 6px; border-radius: 999px; background: #f8df9e; color: #513b0c; font-size: 10px; font-weight: 700; line-height: 1; font-variant-numeric: tabular-nums; }
        .nav-item .tag { margin-left: auto; color: #a8c0aa; font-size: 10px; font-weight: 500; }
        .sidebar-bottom { margin-top: auto; padding: 17px 10px 0; border-top: 1px solid #ffffff24; }
        .admin-chip { display: flex; align-items: center; gap: 10px; min-width: 0; }
        .avatar { width: 36px; height: 36px; flex: none; display: grid; place-items: center; border-radius: 11px; background: #d9e8cf; color: #2f5b3f; font-size: 12px; font-weight:700; }
        .admin-chip strong { display: block; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; font-size: 12px; }
        .admin-chip small { display: block; margin-top: 3px; color: #a9c2af; font-size: 10px; }
        .workspace { min-width: 0; }
        .topbar { height: 64px; border-bottom: 1px solid #e7ebe4; background: #fff; }
        .topbar-inner { width: 100%; max-width: var(--admin-page-width); height: 100%; margin: 0 auto; display: flex; justify-content: space-between; align-items: center; gap: 16px; padding: 0 var(--admin-page-gutter); }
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
        .content { max-width: var(--admin-page-width); margin: 0 auto; padding: 24px var(--admin-page-gutter); }
        .page-heading > div { min-width: 0; }
        .page-heading h1 { overflow-wrap: anywhere; }
        .page-heading { display: flex; align-items: end; justify-content: space-between; gap: 18px; margin-bottom: 20px; }
        .eyebrow { margin: 0 0 7px; color: #698272; font-size: 10px; font-weight:700; letter-spacing: .2em; text-transform: uppercase; }
        h1 { margin: 0; color: #1c3b2b; font-size: 26px; letter-spacing: -.8px; line-height: 1.18; }
        .page-heading p:last-child { margin: 8px 0 0; color: #78877d; font-size: 12px; line-height: 1.5; }
        .date-chip { flex: none; padding: 10px 13px; border: 1px solid #e4e9df; border-radius: 10px; background: #fff; color: #657a68; font-size: 11px; font-weight: 700; }
        .hero { position: relative; min-height: 208px; display: grid; grid-template-columns: minmax(0, 1fr) 295px; align-items: center; overflow: hidden; border-radius: 18px; background: linear-gradient(105deg, #1d513b, #204632); color: #fff; box-shadow: 0 16px 35px #21463215; }
        .hero::before { content: ''; position: absolute; width: 400px; height: 400px; right: 8%; top: -270px; border: 1px solid #ffffff20; border-radius: 50%; box-shadow: 0 0 0 55px #ffffff08, 0 0 0 110px #ffffff05; }
        .hero-copy { position: relative; z-index: 1; padding: 30px clamp(24px, 3vw, 42px); }
        .hero-kicker { display: inline-flex; align-items: center; gap: 7px; color: #d9e9c8; font-size: 10px; font-weight:700; letter-spacing: .14em; text-transform: uppercase; }
        .hero-kicker::before { content: ''; width: 7px; height: 7px; border-radius: 50%; background: #dfbd64; }
        .hero h2 { max-width: 520px; margin: 13px 0 10px; font-size: clamp(19px, 2vw, 24px); letter-spacing: -.045em; line-height: 1.2; }
        .hero p { max-width: 530px; margin: 0; color: #d1e1d2; font-size: 12px; line-height: 1.65; }
        .hero-link { display: inline-flex; align-items: center; gap: 8px; margin-top: 22px; padding: 10px 14px; border-radius: 8px; background: #d9b963; color: #233a2a; font-size: 11px; font-weight:700; text-decoration: none; }
        .hero-link:hover, .hero-link:focus-visible { background: #efcf77; }
        .hero-link .icon { width: 15px; height: 15px; }
        .hero-art { align-self: end; width: 100%; height: 185px; margin-bottom: -1px; }
        .section-title { display: flex; justify-content: space-between; align-items: end; gap: 12px; margin: 24px 0 14px; }
        .section-title h2 { margin: 0; font-size: 16px; letter-spacing: -.3px; }
        .section-title p { margin: 0; color: #88968c; font-size: 11px; }
        .metrics { display: grid; grid-template-columns: repeat(4, minmax(0, 1fr)); gap: 15px; }
        .metric { min-height: 130px; padding: 16px; border: 1px solid #e7ebe3; border-radius: 14px; background: #fff; box-shadow: 0 5px 18px #193d2610; }
        .metric-top { display: flex; align-items: start; justify-content: space-between; gap: 10px; }
        .metric-icon { width: 36px; height: 36px; display: grid; place-items: center; border-radius: 10px; background: #eff5ec; color: #4e7856; }
        .metric:nth-child(2) .metric-icon { background: #fbf3e3; color: #aa7e2f; }
        .metric:nth-child(3) .metric-icon { background: #eaf0f6; color: #52728c; }
        .metric:nth-child(4) .metric-icon { background: #f4eff4; color: #866a89; }
        .metric-icon .icon { width: 19px; height: 19px; }
        .metric-value { margin: 15px 0 4px; color: #233e2c; font-size: 26px; font-weight:700; line-height: 1; }
        .metric-label { margin: 0; color: #566b5b; font-size: 12px; font-weight: 700; }
        .metric-note { margin: 8px 0 0; color: #9ba79d; font-size: 10px; }
        .panels { display: grid; grid-template-columns: minmax(0, 1.35fr) minmax(270px, .85fr); gap: 16px; margin-top: 21px; }
        .panel { min-width: 0; border: 1px solid #e7ebe3; border-radius: 14px; background: #fff; box-shadow: 0 5px 18px #193d2610; }
        .panel-header { display: flex; align-items: start; justify-content: space-between; gap: 12px; padding: 18px 18px 0; }
        .panel-header h2 { margin: 0; font-size: 16px; letter-spacing: -.025em; }
        .panel-header p { margin: 6px 0 0; color: #94a098; font-size: 11px; line-height: 1.5; }
        .panel-badge { flex: none; padding: 6px 9px; border-radius: 7px; background: #f3f5f1; color: #87958b; font-size: 10px; font-weight: 700; }
        .empty-state { display: grid; justify-items: center; align-content: center; min-height: 215px; padding: 20px 24px 29px; text-align: center; }
        .empty-state-icon { width: 64px; height: 64px; display: grid; place-items: center; border-radius: 18px; background: #f2f6ee; color: #6a916e; }
        .empty-state-icon .icon { width: 30px; height: 30px; }
        .empty-state h3 { margin: 14px 0 6px; font-size: 13px; }
        .empty-state p { max-width: 330px; margin: 0; color: #8d9b90; font-size: 11px; line-height: 1.6; }
        .readiness { display: grid; gap: 0; padding: 12px 18px 16px; }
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
        :focus-visible { outline: 2px solid #87aa94; outline-offset: 3px; }
        @media (max-width: 1160px) { .metrics { grid-template-columns: repeat(2, minmax(0, 1fr)); } .modules { grid-template-columns: repeat(2, minmax(0, 1fr)); } }
        @media (max-width: 950px) { .shell { display: block; } .sidebar { display: none; } .topbar { height: 60px; } .mobile-nav { position: relative; display: block; } .mobile-nav > summary { display: grid; place-items: center; width: 38px; height: 38px; border: 1px solid #e3e9e0; border-radius: 9px; cursor: pointer; list-style: none; } .mobile-nav > summary::-webkit-details-marker { display: none; } .mobile-nav[open] .mobile-menu { position: absolute; z-index: 5; top: 47px; left: 0; width: min(270px, calc(100vw - 44px)); max-height: calc(100dvh - 90px); overflow-y: auto; padding: 12px; border: 1px solid #e4e9e1; border-radius: 12px; background: #fff; box-shadow: 0 18px 40px #193d2630; } .mobile-menu .nav-item { color: #47644e; } .mobile-menu .nav-item.active { color: #fff; } .mobile-menu .nav-item .tag { color: #9bab9d; } .topbar .breadcrumb { display: none; } .mobile-brand { display: flex; align-items: center; gap: 9px; margin-right: auto; color: #214b36; font-size: 14px; font-weight:700; letter-spacing: -.045em; } }
        @media (max-width: 700px) { .hero { grid-template-columns: 1fr; } .hero-art { display: none; } .panels { grid-template-columns: 1fr; } .date-chip, .secure-pill { display: none; } .page-heading { align-items: start; } }
        @media (max-width: 540px) { :root { --admin-page-gutter: 16px; } .content { padding: 22px var(--admin-page-gutter); } .topbar .breadcrumb { display: none; } .hero-copy { padding: 22px 18px; } .metrics, .modules { grid-template-columns: 1fr; } .metric { min-height: 126px; } .section-title { align-items: start; flex-direction: column; gap: 5px; } .logout span { display: none; } .logout { padding: 9px; } .footer { flex-direction: column; } }
    </style>
