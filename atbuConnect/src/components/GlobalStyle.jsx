const GlobalStyle = () => (
  <style>{`
@import url('https://fonts.googleapis.com/css2?family=MuseoModerno:wght@500;600;700;800;900&family=Outfit:wght@400;500;600;700;800&display=swap');
    :root{--font-display:'MuseoModerno','Outfit',system-ui,sans-serif;--font-body:'Outfit','MuseoModerno',system-ui,sans-serif}
    *,*::before,*::after{box-sizing:border-box;margin:0;padding:0}
    html{scroll-behavior:smooth;-webkit-tap-highlight-color:transparent;width:100%;max-width:100%;overflow-x:hidden;overscroll-behavior-x:none}
    body{font-family:var(--font-body);background:var(--bg);color:var(--txt);line-height:1.6;width:100%;max-width:100%;overflow-x:hidden;overscroll-behavior-x:none;transition:background .25s,color .25s}
    #root{width:100%;max-width:100%;overflow-x:hidden}
    h1,h2,h3,h4,h5{font-family:var(--font-display);line-height:1.22;letter-spacing:-.015em}
    a{text-decoration:none;color:inherit;cursor:pointer}
    button{cursor:pointer;background:none;border:none;font-family:inherit}
    img{max-width:100%;display:block}
    ::-webkit-scrollbar{width:5px;height:5px}
    ::-webkit-scrollbar-track{background:transparent}
    ::-webkit-scrollbar-thumb{background:var(--brdS);border-radius:10px}
    ::selection{background:#3B82F6;color:#000B18}
    :focus-visible{outline:2px solid #3B82F6;outline-offset:2px}

    /* ── DESIGN TOKENS (soft claymorphism) ──
       Depth comes from a pale top highlight + a tinted bottom shade + a soft ambient shadow.
       Edges are tonal (a hairline a shade darker than the surface), not hard outlines.
       Shadows are blue-tinted so light mode never looks dirty-grey and dark mode
       never collapses into a black blob. */
    .light {
      color-scheme: light;
      --bg: #EFF3F9;
      --surf: #FFFFFF;
      --surfH: #F1F5FA;
      --surfA: #E4ECF5;
      --txt: #0F172A;
      --mut: #475569;
      --faint: #64748B;
      --brd: rgba(255,255,255,.92);
      --brdS: rgba(15,23,42,.12);
      --accent: #2563EB;
      --edge-hi: rgba(255,255,255,.98);
      --edge-lo: rgba(15,23,42,.08);
      --clay-grad: linear-gradient(155deg, #FFFFFF 0%, #F8FAFE 58%, #EEF3FA 100%);
      --clay-inp-grad: linear-gradient(160deg, #FFFFFF 0%, #F7FAFF 100%);
      --sh-1: 0 2px 0 var(--edge-hi) inset, 0 -2px 0 var(--edge-lo) inset, -3px -3px 8px rgba(255,255,255,.92), 0 10px 24px -6px rgba(15,23,42,.12), 0 3px 8px rgba(15,23,42,.06);
      --sh-2: 0 2px 0 var(--edge-hi) inset, 0 -2px 0 var(--edge-lo) inset, -4px -4px 10px rgba(255,255,255,.95), 0 16px 34px -8px rgba(15,23,42,.16), 0 5px 12px rgba(15,23,42,.08);
      --sh-3: 0 2px 0 var(--edge-hi) inset, 0 22px 48px -12px rgba(15,23,42,.24), 0 8px 18px rgba(15,23,42,.10);
      --sh-in: inset 2px 3px 7px rgba(15,23,42,.10), inset -2px -2px 6px rgba(255,255,255,.92);
      --sh-press: inset 2px 4px 8px rgba(15,23,42,.15), inset -1px -1px 4px rgba(255,255,255,.85);
      --r-sm: 14px; --r-md: 18px; --r-lg: 24px; --r-xl: 30px;
      --ease-liquid: cubic-bezier(.22,1.15,.36,1);
    }

    .dark {
      color-scheme: dark;
      --bg: #000000;
      --surf: #111114;
      --surfH: #19191E;
      --surfA: #232329;
      --txt: #F4F6FA;
      --mut: #9CA3AF;
      --faint: #6B7280;
      --brd: rgba(255,255,255,.10);
      --brdS: rgba(255,255,255,.16);
      --accent: #3B82F6;
      --edge-hi: rgba(255,255,255,.09);
      --edge-lo: rgba(0,0,0,.68);
      --clay-grad: linear-gradient(155deg, #17171B 0%, #111114 55%, #09090C 100%);
      --clay-inp-grad: linear-gradient(160deg, #1B1B20 0%, #111114 100%);
      --sh-1: 0 1.5px 0 var(--edge-hi) inset, 0 -2px 0 var(--edge-lo) inset, -2px -2px 6px rgba(255,255,255,.03), 0 10px 24px -6px rgba(0,0,0,.72), 0 3px 8px rgba(0,0,0,.45);
      --sh-2: 0 1.5px 0 var(--edge-hi) inset, 0 -2px 0 var(--edge-lo) inset, -3px -3px 8px rgba(255,255,255,.04), 0 18px 36px -8px rgba(0,0,0,.82), 0 6px 14px rgba(0,0,0,.52);
      --sh-3: 0 2px 0 var(--edge-hi) inset, 0 24px 52px -12px rgba(0,0,0,.90), 0 10px 22px rgba(0,0,0,.62);
      --sh-in: inset 2px 3px 8px rgba(0,0,0,.65), inset -1px -1px 4px rgba(255,255,255,.035);
      --sh-press: inset 2px 4px 10px rgba(0,0,0,.76), inset -1px -1px 3px rgba(255,255,255,.025);
      --r-sm: 14px; --r-md: 18px; --r-lg: 24px; --r-xl: 30px;
      --ease-liquid: cubic-bezier(.22,1.15,.36,1);
    }

    /* ── KEYFRAMES ── */
    @keyframes fadeUp{from{opacity:0;transform:translateY(12px)}to{opacity:1;transform:translateY(0)}}
    @keyframes fadeOut{from{opacity:1}to{opacity:0}}
    @keyframes popOut{from{opacity:1;transform:scale(1) translateY(0)}to{opacity:0;transform:scale(.97) translateY(6px)}}
    @keyframes popIn{0%{opacity:0;transform:scale(.96) translateY(8px)}100%{opacity:1;transform:scale(1) translateY(0)}}
    @keyframes slideDown{from{opacity:0;transform:translateY(-10px)}to{opacity:1;transform:translateY(0)}}
    @keyframes shimmer{0%{background-position:-800px 0}100%{background-position:800px 0}}
    @keyframes pulse{0%,100%{opacity:1}50%{opacity:.5}}
    @keyframes spin{to{transform:rotate(360deg)}}
    @keyframes glow{0%,100%{box-shadow:0 0 0 0 rgba(59,130,246,.4)}50%{box-shadow:0 0 0 8px rgba(59,130,246,0)}}
    @keyframes float{0%,100%{transform:translateY(0)}50%{transform:translateY(-6px)}}

    .fu{animation:fadeUp .4s var(--ease-liquid) both}
    .fu1{animation-delay:.05s}.fu2{animation-delay:.1s}.fu3{animation-delay:.15s}.fu4{animation-delay:.2s}

    .skel{background:linear-gradient(90deg,var(--surfH) 25%,var(--brd) 50%,var(--surfH) 75%);background-size:800px 100%;animation:shimmer 1.4s infinite;border-radius:6px}

   .home-hero{isolation:isolate}
.home-hero-bg{
  position:absolute;inset:0;z-index:-2;
  background-size:cover;background-position:center center;background-repeat:no-repeat;
  pointer-events:none;
  opacity:1;filter:saturate(1.1) contrast(1.05) brightness(.55);
}
.home-hero-overlay{
  position:absolute;inset:0;z-index:-1;pointer-events:none;
  background:
    radial-gradient(ellipse at 50% 30%,rgba(59,130,246,.14) 0%,transparent 60%),
    linear-gradient(180deg,rgba(0,8,20,.35) 0%,rgba(0,8,20,.15) 40%,rgba(0,8,20,.40) 100%);
}
.light .home-hero-bg{
  opacity:1;filter:saturate(1.1) contrast(1.05) brightness(.48);
}
.light .home-hero-overlay{
  background:
    radial-gradient(ellipse at 50% 30%,rgba(59,130,246,.12) 0%,transparent 60%),
    linear-gradient(180deg,rgba(0,8,20,.42) 0%,rgba(0,8,20,.22) 40%,rgba(0,8,20,.42) 100%);
}

    /* ── CARDS & RAISED CLAY SURFACES ── */
    .card,.raised,.fcard{background:var(--clay-grad);border:1.5px solid var(--brd);border-radius:var(--r-lg);box-shadow:var(--sh-1);transition:box-shadow .24s var(--ease-liquid),transform .24s var(--ease-liquid)}
    .card:hover,.fcard:hover{box-shadow:var(--sh-2);transform:translateY(-2px)}
    .card:active{transform:translateY(0);box-shadow:var(--sh-1)}

    /* ── PILLS (Soft 3D Clay Chips) ── */
    .pill{padding:9px 18px;min-height:40px;border-radius:999px;font-size:13px;font-weight:700;background:var(--clay-grad);border:1.5px solid var(--brd);color:var(--mut);cursor:pointer;transition:all .18s var(--ease-liquid);white-space:nowrap;box-shadow:var(--sh-1)}
    .pill:hover{color:var(--txt);transform:translateY(-1px);box-shadow:var(--sh-2)}
    .pill:active{transform:scale(.95);box-shadow:var(--sh-press)}
    .pill.on{background:linear-gradient(180deg,#4F8DF9 0%,#2563EB 55%,#1D4ED8 100%);color:#fff;border-color:rgba(255,255,255,.32);box-shadow:0 2px 0 rgba(255,255,255,.32) inset,0 -2px 0 rgba(0,0,0,.22) inset,0 8px 18px -4px rgba(37,99,235,.48)}

    /* ── BUTTONS (Global Soft 3D Claymorphism Buttons) ── */
    .btn{min-height:46px;height:46px;padding:0 22px;border-radius:999px;font-size:14px;font-weight:800;display:inline-flex;align-items:center;justify-content:center;gap:8px;cursor:pointer;transition:transform .18s var(--ease-liquid),box-shadow .2s ease,background .18s ease,border-color .18s ease;border:1.5px solid var(--brd);box-shadow:var(--sh-1)}
    .btn:active:not(:disabled){transform:scale(.95);box-shadow:var(--sh-press)}
    .btn:disabled{opacity:.55;cursor:not-allowed}
    .btn-pri{background:linear-gradient(180deg,#5294FF 0%,#2563EB 55%,#1D4ED8 100%);color:#fff;border-color:rgba(255,255,255,.34);box-shadow:0 2px 0 rgba(255,255,255,.35) inset,0 -2px 0 rgba(0,0,0,.22) inset,0 10px 22px -6px rgba(37,99,235,.52)}
    .btn-pri:hover:not(:disabled){transform:translateY(-2px);box-shadow:0 2px 0 rgba(255,255,255,.4) inset,0 14px 26px -6px rgba(37,99,235,.62)}
    .btn-gold{background:linear-gradient(180deg,#5294FF 0%,#2563EB 55%,#1D4ED8 100%);color:#fff;border-color:rgba(255,255,255,.34);box-shadow:0 2px 0 rgba(255,255,255,.35) inset,0 10px 22px -6px rgba(37,99,235,.52)}
    .btn-gold:hover:not(:disabled){transform:translateY(-2px)}
    .btn-navy{background:linear-gradient(180deg,#253348 0%,#111827 55%,#090E17 100%);color:#fff;border-color:rgba(255,255,255,.18);box-shadow:0 2px 0 rgba(255,255,255,.22) inset,0 -2px 0 rgba(0,0,0,.4) inset,0 10px 22px -6px rgba(15,23,42,.45)}
    .btn-navy:hover:not(:disabled){transform:translateY(-2px)}
    .dark .btn-navy{background:linear-gradient(180deg,#FFFFFF 0%,#E5ECF6 100%);color:#0A0D12;border-color:rgba(255,255,255,.9);box-shadow:0 2px 0 #fff inset,0 10px 22px -6px rgba(0,0,0,.6)}
    .btn-out{background:var(--clay-grad);color:var(--txt);border:1.5px solid var(--brd);box-shadow:var(--sh-1)}
    .btn-out:hover{transform:translateY(-1px);box-shadow:var(--sh-2)}
    .btn-ghost{background:transparent;color:var(--mut);box-shadow:none;border-color:transparent}
    .btn-ghost:hover{color:var(--txt);background:var(--surfH);box-shadow:var(--sh-1)}

    /* ── INPUTS (Global Soft 3D Claymorphism Capsules matching reference!) ── */
    .inp,input[type="text"],input[type="email"],input[type="password"],input[type="search"]:not(.hs-input),input[type="url"],input[type="tel"],input[type="date"],textarea,select.inp{
      width:100%;height:48px;padding:0 16px;border-radius:var(--r-md);border:1.5px solid var(--brd);
      background:var(--clay-inp-grad);color:var(--txt);font-size:14.5px;font-weight:500;font-family:inherit;
      transition:border-color .18s,box-shadow .2s,transform .18s;box-shadow:var(--sh-1)
    }
    textarea.inp,textarea{padding:13px 16px;height:auto;min-height:104px;resize:vertical;line-height:1.55}
    .inp.err{border-color:#EF4444;box-shadow:0 0 0 3px rgba(239,68,68,.18),var(--sh-1)}
    .field-err{color:#DC2626;font-size:12px;font-weight:600;margin-top:5px}
    .dark .field-err{color:#F87171}
    .inp:focus,input:not(.hs-input):focus,textarea:focus,select.inp:focus{border-color:var(--accent);box-shadow:0 0 0 4px rgba(37,99,235,.20),var(--sh-2);outline:none}
    .inp::placeholder,input:not(.hs-input)::placeholder,textarea::placeholder{color:var(--faint)}
    select.inp{appearance:none;cursor:pointer;background-image:url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='16' height='16' viewBox='0 0 24 24' fill='none' stroke='%2364748B' stroke-width='2.2'%3E%3Cpolyline points='6 9 12 15 18 9'%3E%3C/polyline%3E%3C/svg%3E");background-repeat:no-repeat;background-position:right 14px center;padding-right:38px}
    select,select.inp{color-scheme:inherit}
    select option,select.inp option{background-color:var(--surf);color:var(--txt)}
    .dark select,.dark select.inp{color-scheme:dark}
    .dark select option,.dark select.inp option{background-color:#151B24;color:#EDF2F7}
    .light select,.light select.inp{color-scheme:light}
    .light select option,.light select.inp option{background-color:#FFFFFF;color:#0F172A}

    /* Fix 3-dot dropdown menu stacking context so it always floats above subsequent post cards */
    .fcard{position:relative;z-index:1}
    .fcard--menu-open{z-index:80 !important;position:relative !important}
    .fcard-menu{z-index:120 !important}
    .fcard-body--lead{font-size:16px !important;font-weight:600;color:var(--txt) !important;line-height:1.5;cursor:pointer}

    /* ── TAGS ── */
    .tag{padding:5px 12px;border-radius:999px;background:var(--clay-grad);border:1px solid var(--brd);color:var(--mut);font-size:12px;font-weight:700;cursor:pointer;transition:all .16s;display:inline-block;box-shadow:var(--sh-1)}
    .tag:hover{background:rgba(59,130,246,.15);color:#3B82F6;transform:translateY(-1px)}

    /* ── MODAL (Claymorphic Dome Surface) ── */
    .overlay{position:fixed;inset:0;background:rgba(6,14,28,.62);backdrop-filter:blur(10px);-webkit-backdrop-filter:blur(10px);z-index:2000;display:flex;align-items:center;justify-content:center;padding:16px;animation:fadeIn .2s ease both}
    .overlay.closing{animation:fadeOut .18s ease both}
    @keyframes fadeIn{from{opacity:0}to{opacity:1}}
    .overlay.closing .modal{animation:popOut .18s ease both}
    .modal{background:var(--clay-grad);width:100%;border-radius:var(--r-xl);box-shadow:var(--sh-3);overflow:hidden;animation:popIn .3s var(--ease-liquid) both;border:1.5px solid var(--brd);max-height:min(90dvh,calc(100dvh - 32px));overflow-y:auto;overscroll-behavior:contain;position:relative}
    .modal-x{position:absolute;top:12px;right:12px;z-index:5;width:36px;height:36px;border-radius:50%;display:flex;align-items:center;justify-content:center;background:var(--surfH);border:1px solid var(--brdS);color:var(--txt);box-shadow:var(--sh-1);transition:transform .15s var(--ease-liquid),background .15s}
    .modal-x:hover{background:var(--surfA)}
    .modal-x:active{transform:scale(.92);box-shadow:var(--sh-press)}
    @media(max-width:560px){
      .overlay:not(.auth-modal-overlay){align-items:center;justify-content:center;padding:max(14px,env(safe-area-inset-top)) 14px max(14px,env(safe-area-inset-bottom))}
      .modal{border-radius:24px;width:100%;max-width:min(460px,calc(100vw - 28px));max-height:calc(100dvh - 36px)}
    }

    

    /* ── TOAST ── */
    .toast{padding:12px 22px;border-radius:30px;font-size:14px;font-weight:600;display:flex;align-items:center;gap:10px;box-shadow:0 8px 24px rgba(0,0,0,.2),0 1px 0 rgba(255,255,255,.2) inset;border:1px solid rgba(255,255,255,.18);animation:popIn .28s var(--ease-liquid) both;pointer-events:none}

    /* ── NAV TAB ── */
    .nav-tab{display:flex;align-items:center;gap:8px;padding:10px 16px;border-radius:12px;font-size:14px;font-weight:600;color:var(--mut);cursor:pointer;transition:all .18s;background:none;border:none;font-family:inherit;white-space:nowrap}
    .nav-tab:hover{background:var(--surfH);color:var(--txt)}
    .nav-tab.on{background:#000B18;color:#fff}
    .dark .nav-tab.on{background:#3B82F6;color:#000B18}

    /* ── TOPBAR ── */
    .topbar{position:fixed;top:0;left:0;right:0;z-index:1000;height:68px;background:rgba(0,11,24,.96);backdrop-filter:blur(14px);border-bottom:1px solid rgba(255,255,255,.08);display:flex;align-items:center;justify-content:space-between;padding:0 24px;gap:12px}
    .logo-ic{width:50px;height:45px;border-radius:10px;display:flex;align-items:center;justify-content:center;font-family:'Playfair Display',serif;font-weight:700;font-size:13px;flex-shrink:0}
    .ib{width:38px;height:38px;border-radius:50%;display:flex;align-items:center;justify-content:center;color:#fff;background:rgba(255,255,255,.07);cursor:pointer;transition:all .18s;border:none;position:relative;flex-shrink:0}
    .ib:hover{background:rgba(255,255,255,.15)}
    .av{width:38px;height:38px;border-radius:50%;display:flex;align-items:center;justify-content:center;font-weight:700;font-size:13px;cursor:pointer;transition:all .18s;flex-shrink:0;border:2px solid transparent}
    .av:hover{border-color:#3B82F6}

    :root{--fab-bottom:28px}
    @media(max-width:899px){:root{--fab-bottom:96px}}
    /* ── APP TOPBAR (responsive height) ── */
    .app-main   { padding-top: 68px; }
    @media(max-width:899px){ .app-main { padding-top: 60px; padding-bottom: 96px !important } }

    @media(max-width:700px) {
    }

    /* ── RESPONSIVE VISIBILITY UTILITIES ── */
    @media(min-width:701px){ .hide-desktop{display:none !important} }
    @media(max-width:700px){ .hide-mobile{display:none !important} }
    @media(max-width:480px){ .hide-xs{display:none !important} }
    @media(max-width:580px){ .hide-sm{display:none !important} }

    /* ── SIDEBARS ── */
    .lsb{width:250px;flex-shrink:0;position:sticky;top:100px;height:max-content}
    .lsb-topics{max-height:calc(100dvh - 160px);overflow-y:auto;overscroll-behavior:contain}
    .lsb-topics::-webkit-scrollbar{width:3px}
    .lsb-topics::-webkit-scrollbar-thumb{background:rgba(59,130,246,.3);border-radius:10px}
    @media(max-width:1050px){.lsb{display:none}}
    .rsb{width:280px;flex-shrink:0;position:sticky;top:100px;height:max-content}
    @media(max-width:1200px){.rsb{display:none}}

    /* Mobile-only category picker */
    .mob-only-cat{display:none}
    @media(max-width:1050px){.mob-only-cat{display:block}}

    /* ── QUESTION CARD ── */
    .q-card{background:var(--surf);border:1px solid var(--brd);border-radius:var(--r-lg);padding:22px;margin-bottom:14px;box-shadow:var(--sh-1);cursor:pointer;transition:box-shadow .25s var(--ease-liquid),border-color .2s,transform .25s var(--ease-liquid);position:relative;z-index:0}
    .q-card:hover{box-shadow:var(--sh-2);border-color:var(--brdS);transform:translateY(-2px)}
    .q-card:active{transform:translateY(0);box-shadow:var(--sh-1)}

    /* ── STAFF CARD ── */
    .sc{background:var(--surf);border:1px solid var(--brd);border-radius:var(--r-lg);overflow:hidden;text-align:center;transition:transform .25s var(--ease-liquid),box-shadow .25s,border-color .2s;cursor:pointer;box-shadow:var(--sh-1)}
    .sc:hover{transform:translateY(-4px);box-shadow:var(--sh-2)}

    /* ── STAR RATING ── */
    .star{color:#3B82F6;font-size:18px}
    .star.empty{color:var(--brd)}

    /* ── STEP INDICATOR ── */
    .step-dot{width:32px;height:32px;border-radius:50%;display:flex;align-items:center;justify-content:center;font-size:13px;font-weight:700;transition:all .3s;flex-shrink:0}

    /* ── MOBILE RESPONSIVE ── */
    @media(max-width:700px){
      .topbar{padding:0 12px;gap:8px;height:56px}
      .hide-m{display:none !important}
    }

    /* ── VOTE BUTTONS ── */
    @keyframes votePop{0%{transform:scale(1)}40%{transform:scale(1.4)}100%{transform:scale(1)}}
    .vote-btn{display:flex;align-items:center;justify-content:center;width:30px;height:30px;border-radius:8px;border:none;cursor:pointer;background:transparent;transition:all .15s;font-size:16px}
    .vote-btn:hover{background:var(--surfH)}
    .vote-btn.up.active{color:#F97316;animation:votePop .25s ease}
    .vote-btn.down.active{color:#6366F1;animation:votePop .25s ease}
    .vote-score{font-size:13px;font-weight:800;min-width:28px;text-align:center;transition:color .2s;line-height:1}

    /* ── SEARCH DROPDOWN ── */
    @keyframes dropIn{from{opacity:0;transform:translateY(-6px)}to{opacity:1;transform:translateY(0)}}
    .sch-drop{position:absolute;top:calc(100% + 8px);left:0;right:0;background:var(--surf);border:1px solid var(--brd);border-radius:14px;box-shadow:0 20px 40px rgba(0,0,0,.18);z-index:9999;overflow:hidden;animation:dropIn .18s var(--ease-liquid) both}

    /* ── FAB ── */
    @keyframes fabIn{from{opacity:0;transform:scale(.7) translateY(20px)}to{opacity:1;transform:scale(1) translateY(0)}}
    .fab{position:fixed;bottom:82px;right:20px;z-index:998;width:52px;height:52px;border-radius:50%;background:linear-gradient(135deg,#3B82F6,#2563EB);border:none;cursor:pointer;display:flex;align-items:center;justify-content:center;box-shadow:0 6px 24px rgba(59,130,246,.45);animation:fabIn .4s cubic-bezier(.34,1.56,.64,1);transition:transform .18s,box-shadow .18s}
    .fab:hover{transform:scale(1.1);box-shadow:0 10px 32px rgba(59,130,246,.55)}
    .fab:active{transform:scale(.95)}

    /* ── BACK TO TOP ── */
    @keyframes b2tIn{from{opacity:0;transform:translateY(10px)}to{opacity:1;transform:translateY(0)}}
    .b2t{position:fixed;bottom:148px;right:22px;z-index:997;width:40px;height:40px;border-radius:50%;background:var(--surf);border:1px solid var(--brdS);cursor:pointer;display:flex;align-items:center;justify-content:center;box-shadow:0 4px 12px rgba(0,0,0,.12);animation:b2tIn .3s ease;transition:all .18s}
    .b2t:hover{background:var(--surfH);transform:translateY(-2px)}

    /* ── BOOKMARK ── */
    @keyframes bookmarkPop{0%{transform:scale(1)}50%{transform:scale(1.35)}100%{transform:scale(1)}}
    .bm-active{animation:bookmarkPop .25s ease;color:#3B82F6 !important}

    /* ── REACTION PILL ── */
    .rxn{padding:4px 10px;border-radius:20px;font-size:12px;font-weight:600;border:1px solid var(--brd);background:transparent;cursor:pointer;transition:all .15s;display:inline-flex;align-items:center;gap:5px;color:var(--mut)}
    .rxn:hover{border-color:var(--brdS);background:var(--surfH)}
    .rxn.on{border-color:rgba(59,130,246,.5);background:rgba(59,130,246,.1);color:#3B82F6}

    /* ── READING TIME ── */
    .rt-badge{font-size:11px;color:var(--faint);display:inline-flex;align-items:center;gap:3px}

    /* ── MOBILE PAGE BODY ── */
    @media(max-width:700px){
      .page-body{padding-top:64px !important;padding-bottom:90px !important;padding-left:12px !important;padding-right:12px !important;overflow-x:hidden !important}
      .q-card{border-radius:14px !important;overflow:hidden !important}
      .q-card h3{font-size:14px !important;word-break:break-word;overflow-wrap:break-word}
      .q-card p{word-break:break-word;overflow-wrap:break-word;font-size:12px !important}
      .vote-col{padding:10px 8px !important;min-width:36px}
      .vote-btn{width:24px !important;height:24px !important}
      .vote-score{font-size:11px !important;min-width:20px !important}
      .post-content{padding:12px 12px !important}
      .stats-grid { grid-template-columns: repeat(2, 1fr) !important; }
      .stat-value { font-size: 27px !important; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
      .mob-only-cat { max-width: 100%; margin: 0 auto; padding-top: 10px; }
      .cat-trigger { max-width: 100%; min-width: 0; font-size: 13px !important; padding: 8px 12px !important; }
      .cat-drop { min-width: 0; width: 100%; left: 0; right: 0; }
      .pill { padding: 5px 11px !important; font-size: 11px !important; border-radius: 14px !important; }
      .page-pad { padding-left: 12px !important; padding-right: 12px !important; }
      .feed-wrap, .staff-wrap, .media-wrap, .apply-wrap {padding: 12px 12px 90px !important;}
      .q-card-actions{flex-wrap:nowrap !important;overflow-x:auto;padding-bottom:2px;gap:4px !important;-webkit-overflow-scrolling:touch}
      .q-card-actions button{white-space:nowrap;flex-shrink:0}
      .tags-row{flex-wrap:nowrap !important;overflow-x:auto;-webkit-overflow-scrolling:touch;padding-bottom:2px}
      .pills-row{flex-wrap:nowrap !important;overflow-x:auto;-webkit-overflow-scrolling:touch}
      .cat-trigger{width:100%;justify-content:space-between}
      .feed-filter-bar{flex-direction:column;align-items:stretch !important;gap:10px !important}
    }

    /* ── AUTH MODAL ──
       Static raised frame (the old continuously-spinning conic border was a decorative
       infinite animation and has been removed). Desktop: sliding two-panel layout.
       Mobile (<=650px): single form with a text switch - no stacked blurb panel. */
    .auth-modal-overlay{padding:16px !important;align-items:center !important}
    .auth-shadow-wrap{flex-shrink:0;border-radius:var(--r-xl);animation:popIn .32s var(--ease-liquid) both}
    .overlay.closing .auth-shadow-wrap{animation:popOut .18s ease both}

    .auth-outer{
      position:relative;
      width:min(880px,96vw);
      height:min(566px,calc(100dvh - 48px));
      background:var(--surfA);
      border:1px solid var(--brd);
      border-radius:var(--r-xl);
      box-shadow:var(--sh-3);
      overflow:hidden;
    }
    .auth-inner{
      position:absolute;inset:5px;border-radius:calc(var(--r-xl) - 5px);
      overflow:hidden;background:var(--surf);z-index:1;
      box-shadow:var(--sh-in);
    }

    /* Form panels */
    .auth-form-panel{
      position:absolute;right:0;width:50%;height:100%;
      display:flex;align-items:center;justify-content:center;
      flex-direction:column;padding:36px 32px;text-align:center;
      background:var(--surf);color:var(--txt);z-index:1;
      transition:right .55s var(--ease-liquid),visibility 0s .25s;
      overflow-y:auto;
    }
    .auth-form-panel.auth-register{visibility:hidden}
    .auth-outer.active .auth-form-panel{right:50%}
    .auth-outer.active .auth-form-panel.auth-register{visibility:visible}

    /* Toggle overlay: pointer-events:none so it never blocks the form inputs. */
    .auth-toggle-box{position:absolute;width:100%;height:100%;overflow:hidden;z-index:2;pointer-events:none}
    .auth-toggle-box::before{
      content:'';position:absolute;left:-250%;width:300%;height:100%;
      background:linear-gradient(135deg,#000B18 0%,#03264A 50%,#2563EB 150%);
      border-radius:150px;z-index:2;
      transition:left .6s var(--ease-liquid);
      pointer-events:none;
    }
    .auth-outer.active .auth-toggle-box::before{left:50%}
    .auth-toggle-panel{
      position:absolute;width:50%;height:100%;color:#fff;
      display:flex;flex-direction:column;justify-content:center;align-items:center;
      text-align:center;padding:36px 28px;z-index:3;transition:left .55s var(--ease-liquid),right .55s var(--ease-liquid);
      pointer-events:all;
    }
    .auth-toggle-panel.auth-toggle-left{left:0}
    .auth-outer.active .auth-toggle-panel.auth-toggle-left{left:-50%}
    .auth-toggle-panel.auth-toggle-right{right:-50%}
    .auth-outer.active .auth-toggle-panel.auth-toggle-right{right:0}

    /* Close button - ROOT CAUSE FIX.
       Before: color:#fff on rgba(255,255,255,.14). In the sign-in state the button sits over the
       form panel (background var(--surf) = #FFF in light mode) -> white-on-white, invisible.
       Now: a solid, theme-contrasting disc with a ring, readable on the white form panel, the dark
       toggle gradient, and in both themes. */
    .auth-close{
      position:absolute;top:12px;right:12px;z-index:30;
      width:40px;height:40px;border-radius:50%;
      background:var(--txt);color:var(--surf);
      border:2px solid var(--surf);
      box-shadow:0 0 0 1px var(--brdS),var(--sh-1);
      cursor:pointer;display:flex;align-items:center;justify-content:center;
      transition:transform .15s var(--ease-liquid),box-shadow .15s;
      pointer-events:all;opacity:1;
    }
    .auth-close:hover{transform:scale(1.06)}
    .auth-close:active{transform:scale(.92)}

    .auth-inp{
      width:100%;padding:12px 16px;min-height:46px;border-radius:var(--r-md);
      border:1.5px solid var(--brdS);background:var(--surfH);font-size:14px;color:var(--txt);
      font-family:inherit;transition:border-color .18s,box-shadow .18s,background .18s;outline:none;
      position:relative;z-index:2;box-shadow:var(--sh-in);
    }
    .auth-inp:focus{background:var(--surf);border-color:#3B82F6;box-shadow:var(--sh-in),0 0 0 3px rgba(59,130,246,.3)}
    .auth-inp.err{border-color:#EF4444}
    .auth-inp::placeholder{color:var(--faint)}
    .auth-label{display:block;text-align:left;font-size:12px;font-weight:700;color:var(--mut);margin:0 0 5px 2px}
    .auth-err{text-align:left;color:#DC2626;font-size:12px;font-weight:600;margin:4px 0 0 2px}
    .dark .auth-err{color:#F87171}
    .auth-alert{background:#FEE2E2;color:#B91C1C;border:1px solid #FCA5A5;font-size:13px;font-weight:600;padding:9px 12px;border-radius:var(--r-sm);margin-bottom:12px;text-align:left}
    .dark .auth-alert{background:#450A0A;color:#FCA5A5;border-color:#7F1D1D}
    .auth-btn{
      width:100%;padding:13px;min-height:46px;border-radius:var(--r-md);font-size:15px;font-weight:700;
      font-family:inherit;cursor:pointer;border:1px solid rgba(0,0,0,.25);
      background:#000B18;color:#fff;transition:transform .18s var(--ease-liquid),box-shadow .2s,background .18s;
      display:flex;align-items:center;justify-content:center;gap:8px;
      position:relative;z-index:2;box-shadow:0 1px 0 rgba(255,255,255,.14) inset,0 3px 8px rgba(0,11,24,.3);
    }
    .auth-btn:hover:not(:disabled){background:#03264A;transform:translateY(-1px)}
    .auth-btn:active:not(:disabled){transform:translateY(1px) scale(.99);box-shadow:var(--sh-press)}
    .auth-btn:disabled{opacity:.65;cursor:not-allowed}
    .auth-btn.gold-btn{background:linear-gradient(135deg,#3B82F6,#2563EB);color:#000B18;border-color:#1D4ED8}
    .auth-spinner{width:16px;height:16px;border-radius:50%;border:2px solid currentColor;border-right-color:transparent;animation:spin .7s linear infinite}
    .auth-toggle-btn{
      padding:11px 30px;min-height:44px;border-radius:24px;border:2px solid rgba(255,255,255,.7);
      background:transparent;color:#fff;font-size:14px;font-weight:700;
      font-family:inherit;cursor:pointer;transition:all .18s;pointer-events:all;
    }
    .auth-toggle-btn:hover{background:rgba(255,255,255,.12);border-color:#fff}
    .auth-social-btn{
      width:44px;height:44px;border-radius:var(--r-sm);border:1.5px solid var(--brdS);
      background:var(--surf);font-size:14px;font-weight:700;cursor:pointer;
      color:var(--txt);font-family:inherit;transition:all .15s;display:inline-flex;
      align-items:center;justify-content:center;position:relative;z-index:2;box-shadow:var(--sh-1);
    }
    .auth-social-btn:disabled{opacity:.55;cursor:not-allowed}
    .auth-switch-mobile{display:none}
    .auth-link{background:none;border:none;color:#2563EB;font-weight:700;font-size:13px;cursor:pointer;font-family:inherit;padding:6px 4px;min-height:32px}
    .dark .auth-link{color:#93C5FD}

    /* MOBILE: one form at a time, no blurb panel, nothing wider than the viewport. */
    @media(max-width:650px){
      .auth-modal-overlay{padding:10px !important}
      .auth-shadow-wrap{width:min(96vw,460px)}
      .auth-outer{width:100%;height:auto;max-height:calc(100dvh - 20px);min-height:0;border-radius:var(--r-lg);display:flex}
      .auth-inner{position:relative;inset:auto;margin:4px;border-radius:calc(var(--r-lg) - 4px);width:100%;max-height:calc(100dvh - 30px);overflow-y:auto;flex:1}
      .auth-toggle-box{display:none}
      .auth-form-panel{position:relative;right:auto !important;width:100%;height:auto;padding:52px 20px 20px;transition:none}
      .auth-form-panel.auth-register{display:none}
      .auth-outer.active .auth-form-panel.auth-login{display:none}
      .auth-outer.active .auth-form-panel.auth-register{display:flex;visibility:visible}
      .auth-switch-mobile{display:block;margin-top:10px;font-size:13px;color:var(--mut)}
    }

    /* ── APPLY PAGE FRAME (static raised; the spinning border was removed) ── */
    .apply-border-wrap{position:relative;border-radius:var(--r-xl);background:linear-gradient(145deg,var(--brdS),var(--brd));padding:3px;box-shadow:var(--sh-2)}
    .apply-border-inner{position:relative;z-index:1;background:var(--surf);border-radius:calc(var(--r-xl) - 3px);overflow:hidden}

    /* ── MOBILE DRAWER ── */
    .mob-drawer-overlay{
      position:fixed;inset:0;z-index:2600;
      background:rgba(0,0,0,.55);backdrop-filter:blur(5px);
      overscroll-behavior:none;touch-action:none;
      animation:fadeUp .18s ease;
    }
    .mob-drawer{
      position:absolute;top:0;right:0;width:min(308px,86vw);height:100dvh;max-height:100dvh;
      background:var(--surf);border-left:1px solid var(--brd);
      border-radius:28px 0 0 28px;
      box-shadow:-24px 0 60px rgba(0,0,0,.32);
      display:flex;flex-direction:column;overflow:hidden;overscroll-behavior:contain;
      transform-origin:top right;
      animation:cnDrawerLiquidIn .32s cubic-bezier(.22,1.15,.36,1) both;
    }
    @keyframes cnDrawerLiquidIn{
      0%{opacity:0;transform:translate3d(28px,-14px,0) scale(.88)}
      65%{opacity:1;transform:translate3d(-3px,1px,0) scale(1.01)}
      100%{opacity:1;transform:translate3d(0,0,0) scale(1)}
    }
    .mob-drawer-item{
      display:flex;align-items:center;gap:14px;min-height:48px;
      padding:12px 20px;font-size:15px;font-weight:600;
      color:var(--txt);background:none;border:none;cursor:pointer;
      font-family:inherit;transition:all .15s;text-align:left;width:100%;text-decoration:none;
    }
    .mob-drawer-item:hover{background:var(--surfH)}
    .mob-drawer-item.on{color:#3B82F6;background:rgba(59,130,246,.08)}

    /* ── CATEGORY PICKER ── */
    @keyframes catDrop{from{opacity:0;transform:translateY(-8px) scale(.97)}to{opacity:1;transform:translateY(0) scale(1)}}
    .cat-trigger{
      display:inline-flex;align-items:center;gap:10px;
      padding:10px 16px;border-radius:14px;
      border:1.5px solid var(--brdS);background:var(--surf);
      color:var(--txt);font-size:14px;font-weight:600;
      cursor:pointer;font-family:inherit;transition:all .18s;
      white-space:nowrap;box-shadow:var(--sh-1);
    }
    .cat-trigger:hover{border-color:#3B82F6;background:rgba(59,130,246,.05)}
    .cat-trigger.open{border-color:#3B82F6;box-shadow:0 0 0 3px rgba(59,130,246,.15)}

    .cat-drop{
      position:absolute;top:calc(100% + 8px);left:0;min-width:240px;
      background:var(--surf);border:1.5px solid var(--brdS);
      border-radius:16px;box-shadow:var(--sh-3);
      z-index:9999;overflow:hidden;
      animation:catDrop .2s var(--ease-liquid) both;
    }
    .cat-drop-inner{max-height:320px;overflow-y:auto;padding:6px}
    .cat-drop-inner::-webkit-scrollbar{width:4px}
    .cat-drop-inner::-webkit-scrollbar-thumb{background:rgba(59,130,246,.3);border-radius:10px}
    .cat-item{
      display:flex;align-items:center;gap:10px;
      padding:10px 12px;border-radius:10px;
      border:none;background:transparent;
      color:var(--txt);font-size:14px;font-weight:500;
      cursor:pointer;font-family:inherit;
      transition:all .15s;width:100%;text-align:left;
    }
    .cat-item:hover{background:var(--surfH)}
    .cat-item.on{background:rgba(59,130,246,.12);color:#3B82F6;font-weight:700}


    /* ── DISCOVERY HUB / LIBRARY ── */
    .raised{background:var(--surf);border:1px solid var(--brd);border-radius:var(--r-lg);box-shadow:var(--sh-1)}
    .chip{display:inline-flex;align-items:center;gap:6px;padding:5px 12px;border-radius:999px;font-size:12px;font-weight:700;background:var(--surfH);border:1px solid var(--brdS);color:var(--txt);box-shadow:var(--sh-1);cursor:pointer;font-family:inherit;transition:transform .15s var(--ease-liquid),box-shadow .15s}
    .chip:active{transform:scale(.96);box-shadow:var(--sh-press)}
    .chip .chip-x{opacity:.7}
    .lib-grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(300px,1fr));gap:16px}
    .lib-card{padding:18px;display:flex;flex-direction:column;gap:10px;min-width:0}
    .lib-card h3{font-family:'DM Sans',system-ui,sans-serif;font-size:16px;line-height:1.35;overflow-wrap:anywhere}
    .lib-icon{width:44px;height:52px;border-radius:8px;background:linear-gradient(160deg,#FEE2E2,#FECACA);border:1px solid #FCA5A5;color:#B91C1C;display:flex;align-items:center;justify-content:center;font-size:11px;font-weight:800;letter-spacing:.5px;flex-shrink:0;box-shadow:var(--sh-1)}
    .dark .lib-icon{background:linear-gradient(160deg,#450A0A,#7F1D1D);border-color:#991B1B;color:#FCA5A5}
    .lib-filters{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:12px;padding:16px}
    .lib-dropzone{border:2px dashed var(--brdS);border-radius:var(--r-lg);padding:22px 14px;text-align:center;background:var(--surfH);box-shadow:var(--sh-in);cursor:pointer;transition:border-color .18s,background .18s}
    .lib-dropzone:hover,.lib-dropzone.drag,.lib-dropzone:focus-visible{border-color:#3B82F6;background:var(--surf)}
    .lib-progress{height:8px;border-radius:99px;background:var(--surfA);box-shadow:var(--sh-in);overflow:hidden}
    .lib-progress>div{height:100%;background:linear-gradient(90deg,#3B82F6,#2563EB);transition:width .2s ease}
    .lib-viewer{position:fixed;inset:0;z-index:2100;background:var(--bg);display:flex;flex-direction:column;animation:fadeIn .2s ease both}
    .lib-viewer iframe{flex:1;width:100%;border:0;background:var(--surfA)}
    .hub-tile{display:flex;flex-direction:column;gap:6px;padding:16px;text-align:left;font-family:inherit;color:var(--txt);cursor:pointer;min-width:0}
    .hub-grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(240px,1fr));gap:14px}
    @media(max-width:900px){.lib-filters{grid-template-columns:repeat(2,minmax(0,1fr))}}
    @media(max-width:560px){
      .lib-filters{grid-template-columns:1fr;padding:12px}
      .lib-grid{grid-template-columns:1fr}
      .hub-grid{grid-template-columns:1fr}
    }

    /* ── REDUCED MOTION ── respect the user's OS setting everywhere */
    @media (prefers-reduced-motion: reduce){
      *,*::before,*::after{animation-duration:.01ms !important;animation-iteration-count:1 !important;transition-duration:.01ms !important;scroll-behavior:auto !important}
    }

.fab-ask{height:52px;min-width:52px;padding:0 14px;border-radius:26px;display:flex;align-items:center;justify-content:center;gap:8px;cursor:pointer;
      background:linear-gradient(145deg,#60A5FA,#2563EB);border:1px solid #1D4ED8;color:#000B18;font-family:inherit;font-weight:800;font-size:14px;
      box-shadow:0 1px 0 rgba(255,255,255,.45) inset,0 -1px 0 rgba(0,0,0,.18) inset,0 8px 20px rgba(37,99,235,.4);
      animation:fabIn .35s var(--ease-liquid) both;transition:transform .18s var(--ease-liquid),box-shadow .2s}
    .fab-ask:hover{transform:translateY(-2px);box-shadow:0 1px 0 rgba(255,255,255,.45) inset,0 12px 26px rgba(37,99,235,.5)}
    .fab-ask:active{transform:translateY(1px) scale(.97);box-shadow:var(--sh-press)}
    .fab-ask-label{display:none}
    @media(min-width:701px){.fab-ask-label{display:inline}.fab-ask{padding:0 20px}}
    /* ── SHARE FLASH ── */
    @keyframes shareFlash{0%{background:rgba(16,185,129,.2)}100%{background:transparent}}
  `}</style>
);

export default GlobalStyle;
