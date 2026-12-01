import { useState, useEffect } from "react";
import { useNavigate } from "react-router-dom";
import BrandMark from "../components/BrandMark";
import Ic from "../components/Ic";
import { UNIVERSITY_LIST, useUniversity } from "../university";

const SLIDES = [
  {
    title: "Welcome to\nCampusNetwork",
    sub: "Your Campus. Your Community. Your Connection. Where students across Bauchi State come together to talk, learn, and share in real time.",
    cta: "Next",
    badge: "Bauchi State Campus Hub",
    accent: "#10B981",
    orbs: [
      { icon: "msg", bg: "#2563EB", top: "46%", left: "6%" },
      { icon: "send", bg: "#10B981", top: "6%", left: "48%" },
      { icon: "heart", bg: "#F43F5E", top: "78%", left: "34%" },
      { icon: "cap", bg: "#F59E0B", top: "44%", left: "84%" },
      { icon: "users", bg: "#8B5CF6", top: "14%", left: "16%" },
      { icon: "book", bg: "#0EA5E9", top: "70%", left: "76%" },
    ],
  },
  {
    title: "Live Campus Feeds\n& Communities",
    sub: "Ask questions in your faculty, join clubs and study groups, vote in campus polls, and message verified SUG representatives directly.",
    cta: "Next",
    badge: "Real-Time Discussions",
    accent: "#2563EB",
    orbs: [
      { icon: "trending", bg: "#2563EB", top: "10%", left: "46%" },
      { icon: "users", bg: "#9F1239", top: "48%", left: "8%" },
      { icon: "shield", bg: "#059669", top: "44%", left: "84%" },
      { icon: "heart", bg: "#EC4899", top: "78%", left: "32%" },
      { icon: "bell", bg: "#F59E0B", top: "16%", left: "76%" },
      { icon: "msg", bg: "#6366F1", top: "74%", left: "72%" },
    ],
  },
  {
    title: "Your Academic\nLibrary & Identity",
    sub: "Browse course PDFs organized by faculty, department, and level. Get verified as a student and stay synced across web and mobile.",
    cta: "Choose Your University",
    badge: "3 Universities · 1 Network",
    accent: "#059669",
    orbs: [
      { icon: "file", bg: "#059669", top: "8%", left: "46%" },
      { icon: "cap", bg: "#2563EB", top: "46%", left: "8%" },
      { icon: "check", bg: "#10B981", top: "46%", left: "84%" },
      { icon: "book", bg: "#9F1239", top: "78%", left: "36%" },
      { icon: "shield", bg: "#D97706", top: "16%", left: "16%" },
      { icon: "megaphone", bg: "#7C3AED", top: "70%", left: "76%" },
    ],
  },
];

/**
 * Global Welcome & University Selection Screen (modeled on the "Welcome to Club House" reference):
 * Stage 1: Animated concentric-ring carousel introducing CNET ("Your Campus. Your Community. Your Connection.")
 * Stage 2: Choose Your University (ATBU, FUHSA, SAZU) -> dedicated university welcome screen.
 */
export default function GlobalWelcomePage({ onLogin, startAtPicker = false }) {
  const navigate = useNavigate();
  const { selectUniversity, uniCode } = useUniversity();
  const [stage, setStage] = useState(startAtPicker ? "pick" : "intro");
  const [slide, setSlide] = useState(0);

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
      <div className="gw-card fu">
        {/* Top bar: Back arrow + Skip */}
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

          {stage === "intro" ? (
            <button type="button" className="gw-skip" onClick={() => setStage("pick")}>
              Skip
            </button>
          ) : (
            <span className="gw-step-pill">3 Bauchi State Campuses</span>
          )}
        </div>

        {stage === "intro" ? (
          <div className="gw-intro" key={slide}>
            {/* Concentric Orbital Rings Hero (Club House visual inspiration) */}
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

            <div className="gw-badge">{cur.badge}</div>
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
              style={{ background: `linear-gradient(180deg, ${cur.accent}, #059669)` }}
              onClick={() => {
                if (slide < SLIDES.length - 1) setSlide((s) => s + 1);
                else setStage("pick");
              }}
            >
              <span>{cur.cta}</span>
              <Ic n="arrow" s={17} c="#fff" />
            </button>

            <p className="gw-foot">
              Already have an account?{" "}
              <button type="button" onClick={() => onLogin && onLogin()}>
                Sign In
              </button>
            </p>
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

            <p className="gw-foot" style={{ marginTop: 16 }}>
              Already registered on CNET?{" "}
              <button type="button" onClick={() => onLogin && onLogin()}>
                Sign In directly
              </button>
            </p>
          </div>
        )}
      </div>
    </main>
  );
}
