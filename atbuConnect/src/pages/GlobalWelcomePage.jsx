import { useState, useEffect } from "react";
import { useNavigate } from "react-router-dom";
import BrandMark from "../components/BrandMark";
import Ic from "../components/Ic";
import { UNIVERSITY_LIST, useUniversity } from "../university";
import stu1 from "../images/intro-students-1.webp";
import stu2 from "../images/intro-students-2.webp";
import stu3 from "../images/intro-students-3.webp";

const SLIDES = [
  {
    photo: stu1,
    title: "Welcome to\nCampusNetwork",
    sub: "Your Campus. Your Community. Your Connection. Where students across Bauchi State come together to talk, learn, and share in real time.",
    cta: "Next",
    badge: "Bauchi State Campus Hub",
    accent: "#235347",
    accentGrad: "linear-gradient(180deg, #235347 0%, #163832 60%, #0B2B26 100%)",
    orbs: [
      { icon: "msg", bg: "#2563EB", top: "46%", left: "8%" },
      { icon: "send", bg: "#235347", top: "10%", left: "50%" },
      { icon: "heart", bg: "#6B5560", top: "82%", left: "34%" },
      { icon: "cap", bg: "#0A1730", top: "44%", left: "88%" },
      { icon: "users", bg: "#9E8189", top: "18%", left: "18%" },
      { icon: "book", bg: "#163832", top: "74%", left: "78%" },
    ],
  },
  {
    photo: stu2,
    title: "Live Campus Feeds\n& Communities",
    sub: "Ask questions in your faculty, join clubs and study groups, vote in campus polls, and message verified SUG representatives directly.",
    cta: "Next",
    badge: "Real-Time Discussions",
    accent: "#2563EB",
    accentGrad: "linear-gradient(180deg, #3B82F6 0%, #2563EB 60%, #1D4ED8 100%)",
    orbs: [
      { icon: "trending", bg: "#2563EB", top: "10%", left: "48%" },
      { icon: "users", bg: "#6B5560", top: "48%", left: "10%" },
      { icon: "shield", bg: "#235347", top: "44%", left: "88%" },
      { icon: "heart", bg: "#9E8189", top: "82%", left: "32%" },
      { icon: "bell", bg: "#3E3239", top: "18%", left: "80%" },
      { icon: "msg", bg: "#0B2B26", top: "76%", left: "74%" },
    ],
  },
  {
    photo: stu3,
    title: "Your Academic\nLibrary & Identity",
    sub: "Browse course PDFs organized by faculty, department, and level. Get verified as a student and stay synced across web and mobile.",
    cta: "Choose Your University",
    badge: "3 Universities · 1 Network",
    accent: "#6B5560",
    accentGrad: "linear-gradient(180deg, #9E8189 0%, #6B5560 55%, #3E3239 100%)",
    orbs: [
      { icon: "file", bg: "#235347", top: "10%", left: "48%" },
      { icon: "cap", bg: "#2563EB", top: "46%", left: "10%" },
      { icon: "check", bg: "#163832", top: "46%", left: "88%" },
      { icon: "book", bg: "#6B5560", top: "82%", left: "36%" },
      { icon: "shield", bg: "#3E3239", top: "18%", left: "18%" },
      { icon: "megaphone", bg: "#0A1730", top: "74%", left: "78%" },
    ],
  },
];

/**
 * Global Welcome & University Selection Screen:
 * - Upper orbital icon surface features cross-fading authentic Nigerian student campus photos
 * - Lower curved claymorphic sheet presents the intro copy & 3-university selector (ATBU, FUHSA, SAZU).
 */
export default function GlobalWelcomePage({ user = null, startAtPicker = false }) {
  const navigate = useNavigate();
  const { selectUniversity, uniCode } = useUniversity();
  const [stage, setStage] = useState(startAtPicker ? "pick" : "intro");
  const [slide, setSlide] = useState(0);

  useEffect(() => {
    setStage(startAtPicker ? "pick" : "intro");
  }, [startAtPicker]);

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
    if (user?.isOgAdmin) {
      navigate("/feed", { replace: true });
    } else {
      navigate("/welcome", { replace: true });
    }
  };

  const cur = SLIDES[slide];

  return (
    <main className="gw-shell">
      <div className="gw-card gw-card--hero fu">
        {/* Upper Student Photo Hero Surface (behind the orbital rings & icons!) */}
        <div className="gw-hero-media">
          {SLIDES.map((s, i) => (
            <img
              key={s.photo}
              src={s.photo}
              alt=""
              aria-hidden="true"
              className={`gw-hero-photo${(stage === "pick" ? i === 2 : i === slide) ? " on" : ""}`}
              decoding="async"
              loading={i === 0 ? "eager" : "lazy"}
            />
          ))}
          <div className="gw-hero-scrim" />

          {/* Top bar overlaid cleanly on student hero */}
          <div className="gw-top gw-top--hero">
            {stage === "pick" || slide > 0 ? (
              <button
                type="button"
                className="gw-icon-btn gw-icon-btn--glass"
                aria-label="Back"
                onClick={() => {
                  if (stage === "pick") setStage("intro");
                  else setSlide((s) => Math.max(0, s - 1));
                }}
              >
                <Ic n="arrowL" s={18} c="#fff" />
              </button>
            ) : (
              <span style={{ width: 38 }} />
            )}

            <span className="gw-step-pill gw-step-pill--glass">
              {stage === "pick" ? "3 Bauchi State Campuses" : `${slide + 1} / ${SLIDES.length}`}
            </span>
          </div>

          {stage === "intro" ? (
            /* Concentric Orbital Rings & Floating Icons directly over the student photo! */
            <div className="gw-orbit-stage gw-orbit-stage--photo" aria-hidden="true" key={slide}>
              <div className="gw-ring gw-ring--1 gw-ring--light" />
              <div className="gw-ring gw-ring--2 gw-ring--light" />
              <div className="gw-ring gw-ring--3 gw-ring--light" />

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

              <div className="gw-center-medallion gw-center-medallion--glass">
                <BrandMark size={74} bare />
              </div>
            </div>
          ) : (
            <div className="gw-picker-hero-brand">
              <BrandMark size={66} bare />
              <span className="gw-picker-hero-sub">Your Campus · Your Community · Your Connection</span>
            </div>
          )}
        </div>

        {/* Curved Lower Claymorphic Body */}
        <div className="gw-body">
          {stage === "intro" ? (
            <div className="gw-intro" key={slide}>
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
                <h1 className="gw-title" style={{ marginTop: 2 }}>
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
      </div>
    </main>
  );
}
