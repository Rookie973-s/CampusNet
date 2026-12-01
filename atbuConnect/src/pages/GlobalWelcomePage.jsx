import { useState, useEffect } from "react";
import { useNavigate } from "react-router-dom";
import BrandMark from "../components/BrandMark";
import Ic from "../components/Ic";
import { UNIVERSITY_LIST, useUniversity } from "../university";
import bg1 from "../images/bg.webp";
import bg2 from "../images/bgg.webp";
import bg3 from "../images/bggg.webp";
import bg4 from "../images/bgggg.webp";

const BG_SLIDES = [bg1, bg2, bg3, bg4];

const SLIDES = [
  {
    title: "Welcome to\nCampusNetwork",
    sub: "Your Campus. Your Community. Your Connection. Where students across Bauchi State come together to talk, learn, and share in real time.",
    cta: "Next",
    badge: "Bauchi State Campus Hub",
    accent: "#235347",
    accentGrad: "linear-gradient(180deg, #235347 0%, #163832 60%, #0B2B26 100%)",
    orbs: [
      { icon: "msg", bg: "#2563EB", top: "46%", left: "6%" },
      { icon: "send", bg: "#235347", top: "6%", left: "48%" },
      { icon: "heart", bg: "#6B5560", top: "78%", left: "34%" },
      { icon: "cap", bg: "#0A1730", top: "44%", left: "84%" },
      { icon: "users", bg: "#9E8189", top: "14%", left: "16%" },
      { icon: "book", bg: "#163832", top: "70%", left: "76%" },
    ],
  },
  {
    title: "Live Campus Feeds\n& Communities",
    sub: "Ask questions in your faculty, join clubs and study groups, vote in campus polls, and message verified SUG representatives directly.",
    cta: "Next",
    badge: "Real-Time Discussions",
    accent: "#2563EB",
    accentGrad: "linear-gradient(180deg, #3B82F6 0%, #2563EB 60%, #1D4ED8 100%)",
    orbs: [
      { icon: "trending", bg: "#2563EB", top: "10%", left: "46%" },
      { icon: "users", bg: "#6B5560", top: "48%", left: "8%" },
      { icon: "shield", bg: "#235347", top: "44%", left: "84%" },
      { icon: "heart", bg: "#9E8189", top: "78%", left: "32%" },
      { icon: "bell", bg: "#3E3239", top: "16%", left: "76%" },
      { icon: "msg", bg: "#0B2B26", top: "74%", left: "72%" },
    ],
  },
  {
    title: "Your Academic\nLibrary & Identity",
    sub: "Browse course PDFs organized by faculty, department, and level. Get verified as a student and stay synced across web and mobile.",
    cta: "Choose Your University",
    badge: "3 Universities · 1 Network",
    accent: "#6B5560",
    accentGrad: "linear-gradient(180deg, #9E8189 0%, #6B5560 55%, #3E3239 100%)",
    orbs: [
      { icon: "file", bg: "#235347", top: "8%", left: "46%" },
      { icon: "cap", bg: "#2563EB", top: "46%", left: "8%" },
      { icon: "check", bg: "#163832", top: "46%", left: "84%" },
      { icon: "book", bg: "#6B5560", top: "78%", left: "36%" },
      { icon: "shield", bg: "#3E3239", top: "16%", left: "16%" },
      { icon: "megaphone", bg: "#0A1730", top: "70%", left: "76%" },
    ],
  },
];

/**
 * Global Welcome & University Selection Screen:
 * - Cross-fading campus background carousel (matching Welcome Page)
 * - Stage 1: Animated concentric-ring carousel introducing CNET
 * - Stage 2: Choose Your University (ATBU, FUHSA, SAZU) -> dedicated university welcome screen.
 */
export default function GlobalWelcomePage({ startAtPicker = false }) {
  const navigate = useNavigate();
  const { selectUniversity, uniCode } = useUniversity();
  const [stage, setStage] = useState(startAtPicker ? "pick" : "intro");
  const [slide, setSlide] = useState(0);
  const [bgIdx, setBgIdx] = useState(0);

  useEffect(() => {
    setStage(startAtPicker ? "pick" : "intro");
  }, [startAtPicker]);

  // Cross-fading background image carousel (just like LandingPage / HomePage)
  useEffect(() => {
    if (window.matchMedia?.("(prefers-reduced-motion: reduce)").matches) return;
    const id = setInterval(() => {
      if (!document.hidden) setBgIdx((i) => (i + 1) % BG_SLIDES.length);
    }, 5500);
    return () => clearInterval(id);
  }, []);

  useEffect(() => {
    if (stage !== "intro") return;
    if (window.matchMedia?.("(prefers-reduced-motion: reduce)").matches) return;
    const id = setInterval(() => {
      setSlide((s) => (s < SLIDES.length - 1 ? s + 1 : s));
    }, 5500);
    return () => clearInterval(id);
  }, [stage]);

  const pickUniversity = (code) => {
    selectUniversity(code, { markChosen: true });
    navigate("/welcome", { replace: true });
  };

  const cur = SLIDES[slide];

  return (
    <main className="gw-shell">
      {/* Cross-fading campus photo carousel behind the intro card */}
      <div className="gw-bg-wrap" aria-hidden="true">
        {BG_SLIDES.map((src, i) => (
          <img
            key={src}
            src={src}
            alt=""
            className={`gw-bg-img${i === bgIdx ? " on" : ""}`}
            decoding="async"
            loading={i === 0 ? "eager" : "lazy"}
          />
        ))}
        <div className="gw-bg-scrim" />
      </div>

      <div className="gw-card fu">
        {/* Top bar: Back arrow when navigating slides or picker (no Skip button) */}
        <div className="gw-top">
          {stage === "pick" || slide > 0 ? (
            <button
              type="button"
              className="gw-icon-btn"
              aria-label="Back"
              onClick={() => {
                if (stage === "pick") setStage("intro");
                else setSlide((s) => Math.max(0, s - 1));
              }}
            >
              <Ic n="arrowL" s={18} />
            </button>
          ) : (
            <span style={{ width: 38 }} />
          )}

          <span className="gw-step-pill">
            {stage === "pick" ? "3 Bauchi State Campuses" : `${slide + 1} / ${SLIDES.length}`}
          </span>
        </div>

        {stage === "intro" ? (
          <div className="gw-intro" key={slide}>
            {/* Concentric Orbital Rings Hero */}
            <div className="gw-orbit-stage" aria-hidden="true">
              <div className="gw-ring gw-ring--1" />
              <div className="gw-ring gw-ring--2" />
              <div className="gw-ring gw-ring--3" />

              {cur.orbs.map((o, idx) => (
                <span
                  key={idx}
                  className="gw-orb"
                  style={{
                    top: o.top,
                    left: o.left,
                    background: o.bg,
                    animationDelay: `${idx * 0.35}s`,
                  }}
                >
                  <Ic n={o.icon} s={15} c="#fff" />
                </span>
              ))}

              <div className="gw-center-medallion">
                <BrandMark size={76} bare />
              </div>
            </div>

            <div className="gw-badge" style={{ color: cur.accent }}>{cur.badge}</div>
            <h1 className="gw-title">
              {cur.title.split("\n").map((line, i) => (
                <span key={i} style={{ display: "block" }}>{line}</span>
              ))}
            </h1>
            <p className="gw-sub">{cur.sub}</p>

            {/* Expanding pill carousel dots */}
            <div className="gw-dots" role="tablist" aria-label="Introduction slides">
              {SLIDES.map((_, i) => (
                <button
                  key={i}
                  type="button"
                  role="tab"
                  aria-selected={i === slide}
                  aria-label={`Slide ${i + 1}`}
                  className={`gw-dot${i === slide ? " on" : ""}`}
                  style={i === slide ? { background: cur.accent } : undefined}
                  onClick={() => setSlide(i)}
                />
              ))}
            </div>

            <button
              type="button"
              className="gw-cta"
              style={{ background: cur.accentGrad }}
              onClick={() => {
                if (slide < SLIDES.length - 1) setSlide((s) => s + 1);
                else setStage("pick");
              }}
            >
              <span>{cur.cta}</span>
              <Ic n="arrow" s={17} c="#fff" />
            </button>
          </div>
        ) : (
          <div className="gw-picker fu">
            <div className="gw-picker-head">
              <BrandMark size={54} bare />
              <div className="gw-badge" style={{ marginTop: 10 }}>
                Your Campus. Your Community. Your Connection.
              </div>
              <h1 className="gw-title" style={{ marginTop: 8 }}>
                Choose Your University
              </h1>
              <p className="gw-sub" style={{ marginBottom: 4 }}>
                Select your campus to enter your dedicated university space, faculties, library, and community.
              </p>
            </div>

            <div className="gw-uni-list">
              {UNIVERSITY_LIST.map((u) => {
                const isSelected = uniCode === u.code;
                return (
                  <button
                    key={u.code}
                    type="button"
                    className={`gw-uni-card${isSelected ? " active" : ""}`}
                    onClick={() => pickUniversity(u.code)}
                    style={{ "--u-pri": u.primary, "--u-acc": u.accent, "--u-lit": u.accentLight }}
                  >
                    <div className="gw-uni-badge" style={{ background: u.gradient }}>
                      <span>{u.shortName}</span>
                    </div>
                    <div className="gw-uni-info">
                      <strong>{u.name}</strong>
                      <span>{u.location}</span>
                    </div>
                    <span className="gw-uni-go" style={{ color: u.accent }}>
                      <Ic n="arrow" s={17} c={u.accent} />
                    </span>
                  </button>
                );
              })}
            </div>
          </div>
        )}
      </div>
    </main>
  );
}
