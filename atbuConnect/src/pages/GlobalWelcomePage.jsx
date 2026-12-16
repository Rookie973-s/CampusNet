import { useState, useEffect, useRef } from "react";
import { useNavigate } from "react-router-dom";
import BrandMark from "../components/BrandMark";
import Ic from "../components/Ic";
import { SCENE_AVATARS } from "../components/ui/UserAvatar";
import { UNIVERSITY_LIST, useUniversity } from "../university";

const STAGES = [
  {
    key: "welcome",
    headline: "Welcome to Campus Network",
    subtitle: "Your campus, your community, your connection — all in one place.",
    accent: "#F97316",
    backdrop: "linear-gradient(135deg, #FDBA74 0%, #FB923C 100%)",
    shape: "diag-left",
  },
  {
    key: "feeds",
    headline: "Live campus feeds & communities",
    subtitle: "Ask questions, read real student answers and join communities built around what you love.",
    accent: "#2563EB",
    backdrop: "linear-gradient(180deg, #93C5FD 0%, #3B82F6 100%)",
    shape: "arch-bottom",
  },
  {
    key: "library",
    headline: "Your library & your identity",
    subtitle: "Download course PDFs, find verified SUG representatives and build your student profile.",
    accent: "#16A34A",
    backdrop: "linear-gradient(135deg, #86EFAC 0%, #22C55E 100%)",
    shape: "diag-right",
  },
];

function StageAvatarScene({ stage }) {
  if (stage.key === "welcome") {
    return (
      <div className="onb-scene onb-scene--diag-left">
        <div className="onb-shape onb-shape--diag-left" style={{ background: stage.backdrop }} />
        <div className="onb-avatar-hero">
          <img
            src={SCENE_AVATARS.wave}
            alt="Student waving warmly"
            width={216}
            height={216}
            loading="eager"
            decoding="async"
          />
        </div>
        <span className="onb-float-pill onb-float-pill--tr">
          <Ic n="cap" s={14} c="#F97316" /> Bauchi Campuses
        </span>
      </div>
    );
  }
  if (stage.key === "feeds") {
    return (
      <div className="onb-scene onb-scene--arch">
        <div className="onb-shape onb-shape--arch" style={{ background: stage.backdrop }} />
        <div className="onb-bubble onb-bubble--1">“Anyone got MTH201 past questions?”</div>
        <div className="onb-bubble onb-bubble--2">“Just uploaded to Library!”</div>
        <div className="onb-cluster">
          <img
            className="onb-cluster-av onb-cluster-av--left"
            src={SCENE_AVATARS.glasses}
            alt=""
            width={92}
            height={92}
            loading="lazy"
            decoding="async"
          />
          <img
            className="onb-cluster-av onb-cluster-av--center"
            src={SCENE_AVATARS.female}
            alt="Students chatting"
            width={122}
            height={122}
            loading="lazy"
            decoding="async"
          />
          <img
            className="onb-cluster-av onb-cluster-av--right"
            src={SCENE_AVATARS.wave}
            alt=""
            width={92}
            height={92}
            loading="lazy"
            decoding="async"
          />
        </div>
      </div>
    );
  }
  return (
    <div className="onb-scene onb-scene--diag-right">
      <div className="onb-shape onb-shape--diag-right" style={{ background: stage.backdrop }} />
      <div className="onb-avatar-hero">
        <img
          src={SCENE_AVATARS.books}
          alt="Student holding textbooks with student ID"
          width={216}
          height={216}
          loading="lazy"
          decoding="async"
        />
      </div>
      <span className="onb-float-pill onb-float-pill--tl">
        <Ic n="file" s={14} c="#16A34A" /> Course PDFs
      </span>
      <span className="onb-float-pill onb-float-pill--br">
        <Ic n="check" s={14} c="#16A34A" /> Verified ID
      </span>
    </div>
  );
}

/**
 * §5 3-Stage Onboarding ("Choose University" reference) + lightly restyled University List.
 * Preserves existing routing (/intro, /choose-university) and selection logic (ATBU, FUHSA, SAZU).
 */
export default function GlobalWelcomePage({ user = null, startAtPicker = false }) {
  const navigate = useNavigate();
  const { selectUniversity, uniCode } = useUniversity();
  const [stage, setStage] = useState(startAtPicker ? "pick" : "intro");
  const [slide, setSlide] = useState(0);
  const swipeStart = useRef(null);

  useEffect(() => {
    setStage(startAtPicker ? "pick" : "intro");
  }, [startAtPicker]);

  const pickUniversity = (code) => {
    selectUniversity(code, { markChosen: true });
    if (user?.isOgAdmin) {
      navigate("/feed", { replace: true });
    } else {
      navigate("/welcome", { replace: true });
    }
  };

  const handleNext = () => {
    if (slide < STAGES.length - 1) setSlide((s) => s + 1);
    else setStage("pick");
  };

  const onTouchStart = (e) => {
    swipeStart.current = e.touches?.[0]?.clientX ?? null;
  };
  const onTouchEnd = (e) => {
    if (swipeStart.current == null) return;
    const endX = e.changedTouches?.[0]?.clientX ?? swipeStart.current;
    const dx = endX - swipeStart.current;
    swipeStart.current = null;
    if (Math.abs(dx) < 42) return;
    if (dx < 0) handleNext();
    else if (slide > 0) setSlide((s) => s - 1);
  };

  const cur = STAGES[slide];
  const progress = (slide + 1) / STAGES.length;
  const ringR = 31;
  const ringC = 2 * Math.PI * ringR;
  const ringOffset = ringC * (1 - progress);
  const isFinalStage = slide === STAGES.length - 1;

  return (
    <main className="onb-shell">
      <div
        className="onb-card cn-page-enter"
        onTouchStart={stage === "intro" ? onTouchStart : undefined}
        onTouchEnd={stage === "intro" ? onTouchEnd : undefined}
      >
        {/* Top chrome: Back button + step indicator */}
        <div className="onb-top">
          {stage === "pick" || slide > 0 ? (
            <button
              type="button"
              className="onb-back cn-press"
              aria-label="Back"
              onClick={() => {
                if (stage === "pick") setStage("intro");
                else setSlide((s) => Math.max(0, s - 1));
              }}
            >
              <Ic n="arrowL" s={18} />
            </button>
          ) : (
            <span style={{ width: 44, height: 44 }} />
          )}
          <span className="onb-step-pill">
            {stage === "pick" ? "3 Bauchi Campuses" : `${slide + 1} / ${STAGES.length}`}
          </span>
        </div>

        {stage === "intro" ? (
          <div className="onb-stage" key={cur.key}>
            <StageAvatarScene stage={cur} />

            <div className="onb-copy">
              <h1 className="onb-title">{cur.headline}</h1>
              <p className="onb-sub">{cur.subtitle}</p>
            </div>

            {/* Page dots */}
            <div className="onb-dots" role="tablist" aria-label="Onboarding stages">
              {STAGES.map((s, i) => (
                <button
                  key={s.key}
                  type="button"
                  role="tab"
                  aria-selected={i === slide}
                  aria-label={`Stage ${i + 1}: ${s.headline}`}
                  className={`onb-dot${i === slide ? " on" : ""}`}
                  style={i === slide ? { background: cur.accent } : undefined}
                  onClick={() => setSlide(i)}
                />
              ))}
            </div>

            {/* Circular arrow button with animated progress ring -> Choose university on stage 3 */}
            <div className="onb-cta-wrap">
              {isFinalStage ? (
                <button
                  type="button"
                  className="onb-final-btn cn-press"
                  style={{ background: cur.accent }}
                  onClick={handleNext}
                >
                  <span>Choose university</span>
                  <span className="onb-final-arrow" aria-hidden="true">
                    <Ic n="arrow" s={17} c="#fff" />
                  </span>
                </button>
              ) : (
                <button
                  type="button"
                  className="onb-ring-btn cn-press"
                  aria-label="Next stage"
                  onClick={handleNext}
                >
                  <svg className="onb-ring-svg" width="72" height="72" viewBox="0 0 72 72" aria-hidden="true">
                    <circle cx="36" cy="36" r={ringR} className="onb-ring-track" />
                    <circle
                      cx="36"
                      cy="36"
                      r={ringR}
                      className="onb-ring-fill"
                      style={{
                        stroke: cur.accent,
                        strokeDasharray: ringC,
                        strokeDashoffset: ringOffset,
                      }}
                    />
                  </svg>
                  <span className="onb-ring-inner" style={{ background: slide === 0 ? "#0F172A" : cur.accent }}>
                    <Ic n="arrow" s={20} c="#fff" />
                  </span>
                </button>
              )}
            </div>
          </div>
        ) : (
          /* Lightly restyled University List — exact existing structure & selection logic preserved */
          <div className="onb-picker cn-page-enter">
            <div className="onb-picker-brand">
              <BrandMark size={54} bare />
              <span className="onb-picker-tag">Your Campus · Your Community · Your Connection</span>
            </div>
            <h1 className="onb-title" style={{ marginBottom: 8 }}>
              Choose Your University
            </h1>
            <p className="onb-sub" style={{ marginBottom: 20 }}>
              Select your campus to enter your dedicated university space, faculties, library, and community.
            </p>

            <div className="gw-uni-list">
              {UNIVERSITY_LIST.map((u, idx) => {
                const isSelected = uniCode === u.code;
                return (
                  <button
                    key={u.code}
                    type="button"
                    className={`gw-uni-card onb-uni-card cn-press${isSelected ? " active" : ""}`}
                    onClick={() => pickUniversity(u.code)}
                    style={{
                      "--u-pri": u.primary,
                      "--u-acc": u.accent,
                      "--u-lit": u.accentLight,
                      animationDelay: `${idx * 55}ms`,
                    }}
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
