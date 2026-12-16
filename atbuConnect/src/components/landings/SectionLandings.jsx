import { useEffect, useRef, useState } from "react";
import Ic from "../Ic";
import { SCENE_AVATARS } from "../ui/UserAvatar";

/**
 * §17 Single config flag:
 * - false (default): each landing (SUG, Library, Communities) shows once per account,
 *   with Skip and an info (ⓘ) button to revisit anytime.
 * - true: shows every visit.
 */
export const SHOW_LANDINGS_EVERY_VISIT = false;

function storageKey(section, userId) {
  return `cn_landing_seen_${section}_${userId || "guest"}`;
}

export function useSectionLanding(section, userId) {
  const [showLanding, setShowLanding] = useState(() => {
    if (SHOW_LANDINGS_EVERY_VISIT) return true;
    try {
      return !localStorage.getItem(storageKey(section, userId));
    } catch {
      return true;
    }
  });

  useEffect(() => {
    if (SHOW_LANDINGS_EVERY_VISIT) {
      setShowLanding(true);
      return;
    }
    try {
      setShowLanding(!localStorage.getItem(storageKey(section, userId)));
    } catch {
      setShowLanding(false);
    }
  }, [section, userId]);

  const dismiss = () => {
    try {
      localStorage.setItem(storageKey(section, userId), "1");
    } catch { /* ignore */ }
    setShowLanding(false);
  };

  const revisit = () => setShowLanding(true);

  return { showLanding, dismiss, revisit };
}

/* ═══════════════════════════════════════════════════════════════════════════
   §6 SUG LANDING — Dark canvas, avatar chat-bubble cluster, 3 slides, Continue + Skip
   ═══════════════════════════════════════════════════════════════════════════ */
const SUG_SLIDES = [
  {
    headline: "Meet your SUG",
    sub: "Know the Students' Union Government officials who represent your campus.",
    bubbles: [
      { av: SCENE_AVATARS.sug, name: "SUG President", msg: "Welcome! Our office is open to every student.", badge: "❤️ 12", align: "left" },
      { av: SCENE_AVATARS.female, name: "Amina · 300L", msg: "When is the portal closing for course reg?", badge: "", align: "right" },
      { av: SCENE_AVATARS.glasses, name: "Welfare Officer", msg: "Extended till Friday — check the notice board!", badge: "👍 8", align: "left" },
    ],
  },
  {
    headline: "Swipe through your representatives",
    sub: "Browse cards, check roles and ratings, tap any card for full details.",
    bubbles: [
      { av: SCENE_AVATARS.sug, name: "Faculty Rep", msg: "Verified SUG badge on every official profile.", badge: "⭐ 4.9", align: "left" },
      { av: SCENE_AVATARS.wave, name: "Ibrahim · 200L", msg: "Love how easy it is to find our faculty rep!", badge: "", align: "right" },
      { av: SCENE_AVATARS.female, name: "Director of Academics", msg: "Swipe left/right or tap to view our full office bio.", badge: "🔥 5", align: "left" },
    ],
  },
  {
    headline: "Rate and engage",
    sub: "Share your experience and reach the right office.",
    bubbles: [
      { av: SCENE_AVATARS.glasses, name: "Student Voice", msg: "Rated 5 stars — resolved our hostel water issue fast!", badge: "⭐ 5.0", align: "left" },
      { av: SCENE_AVATARS.sug, name: "PRO · SUG", msg: "Message any official directly inside Campus Network.", badge: "", align: "right" },
      { av: SCENE_AVATARS.wave, name: "Direct Office Chat", msg: "Transparent feedback that keeps leadership accountable.", badge: "👍 14", align: "left" },
    ],
  },
];

export function SugLanding({ onContinue }) {
  const [step, setStep] = useState(0);
  const slide = SUG_SLIDES[step];
  const isLast = step === SUG_SLIDES.length - 1;

  return (
    <section className="land-shell land-shell--sug cn-page-enter" aria-label="SUG introduction">
      <div className="land-sug-card">
        <div className="land-sug-orbits" aria-hidden="true" />
        <div className="land-top-row">
          <span className="land-pill land-pill--dark">Students&apos; Union Government</span>
          <button type="button" className="land-skip land-skip--dark cn-press" onClick={onContinue}>
            Skip
          </button>
        </div>

        {/* Stacked chat-bubble cluster with avatars */}
        <div className="land-sug-bubbles" key={step}>
          {slide.bubbles.map((b, i) => (
            <div
              key={i}
              className={`land-chat-bubble land-chat-bubble--${b.align}`}
              style={{ animationDelay: `${i * 75}ms` }}
            >
              <img src={b.av} alt="" width={42} height={42} loading="eager" decoding="async" />
              <div className="land-chat-text">
                <strong>{b.name}</strong>
                <span>{b.msg}</span>
              </div>
              {b.badge && <span className="land-chat-react">{b.badge}</span>}
            </div>
          ))}
        </div>

        <div className="land-sug-copy" key={`c-${step}`}>
          <h1>{slide.headline}</h1>
          <p>{slide.sub}</p>
        </div>

        <div className="land-dots" role="tablist" aria-label="SUG tour slides">
          {SUG_SLIDES.map((s, i) => (
            <button
              key={s.headline}
              type="button"
              role="tab"
              aria-selected={i === step}
              aria-label={s.headline}
              className={`land-dot land-dot--light${i === step ? " on" : ""}`}
              onClick={() => setStep(i)}
            />
          ))}
        </div>

        <div className="land-sug-actions">
          <button
            type="button"
            className="land-sug-primary cn-press"
            onClick={() => (isLast ? onContinue() : setStep((s) => s + 1))}
          >
            <span>{isLast ? "Meet the SUG" : "Continue"}</span>
            <span className="land-sug-arrow" aria-hidden="true">
              <Ic n="arrow" s={18} c="#130D2E" />
            </span>
          </button>
        </div>
      </div>
    </section>
  );
}

/* ═══════════════════════════════════════════════════════════════════════════
   §8 LIBRARY (PDF) LANDING — Coloured arcs, student-with-books avatar, curved sheet,
   interactive Slide-to-Continue pill (tap works too for accessibility)
   ═══════════════════════════════════════════════════════════════════════════ */
export function LibraryLanding({ onContinue }) {
  const trackRef = useRef(null);
  const [dragX, setDragX] = useState(0);
  const [maxX, setMaxX] = useState(210);
  const [dragging, setDragging] = useState(false);
  const startX = useRef(0);

  const onPointerDown = (e) => {
    const rect = trackRef.current?.getBoundingClientRect();
    const limit = rect ? Math.max(120, rect.width - 62) : 210;
    setMaxX(limit);
    startX.current = e.clientX ?? e.touches?.[0]?.clientX ?? 0;
    setDragging(true);
    e.currentTarget.setPointerCapture?.(e.pointerId);
  };

  const onPointerMove = (e) => {
    if (!dragging) return;
    const x = e.clientX ?? e.touches?.[0]?.clientX ?? startX.current;
    const dx = Math.max(0, Math.min(maxX, x - startX.current));
    setDragX(dx);
  };

  const onPointerUp = () => {
    if (!dragging) return;
    setDragging(false);
    if (dragX >= maxX * 0.65) {
      setDragX(maxX);
      setTimeout(onContinue, 140);
    } else {
      setDragX(0);
    }
  };

  return (
    <section className="land-shell cn-page-enter" aria-label="Campus Library introduction">
      <div className="land-pdf-card">
        {/* Coloured arcs + student holding documents/books avatar */}
        <div className="land-pdf-hero">
          <div className="land-pdf-arcs" aria-hidden="true">
            <span className="arc arc--1" />
            <span className="arc arc--2" />
            <span className="arc arc--3" />
          </div>
          <div className="land-pdf-avatar">
            <img
              src={SCENE_AVATARS.books}
              alt="Student holding course books and PDFs"
              width={210}
              height={210}
              loading="eager"
              decoding="async"
            />
          </div>
        </div>

        {/* Curved white/dark bottom sheet */}
        <div className="land-pdf-sheet">
          <h1>Your campus library, in your pocket.</h1>
          <p>
            Download course PDFs, past questions and study materials shared by students on your campus.
          </p>

          {/* Slide-to-continue pill (accessible tap works too!) */}
          <div
            ref={trackRef}
            className="land-slide-track"
            role="button"
            tabIndex={0}
            aria-label="Continue to Campus Library"
            onClick={() => { if (!dragging && dragX < 8) onContinue(); }}
            onKeyDown={(e) => { if (e.key === "Enter" || e.key === " ") { e.preventDefault(); onContinue(); } }}
          >
            <span
              className="land-slide-knob"
              style={{
                transform: `translate3d(${dragX}px, 0, 0)`,
                transition: dragging ? "none" : "transform 260ms var(--m-ease-out, cubic-bezier(0.22,1,0.36,1))",
              }}
              onPointerDown={onPointerDown}
              onPointerMove={onPointerMove}
              onPointerUp={onPointerUp}
              onPointerCancel={onPointerUp}
              onClick={(e) => { e.stopPropagation(); if (dragX < 8) onContinue(); }}
            >
              <Ic n="check" s={20} c="#0F172A" stroke={2.8} />
            </span>
            <span className="land-slide-label" style={{ opacity: Math.max(0.25, 1 - dragX / Math.max(1, maxX)) }}>
              Continue
            </span>
            <span className="land-slide-chevrons" aria-hidden="true">
              <span>›</span><span>›</span><span>›</span>
            </span>
          </div>
        </div>
      </div>
    </section>
  );
}

/* ═══════════════════════════════════════════════════════════════════════════
   §9 COMMUNITIES LANDING — Soft gradient, group avatar, floating badges,
   highlighted word, Skip + primary pill with arrow, pagination dots
   ═══════════════════════════════════════════════════════════════════════════ */
const COMM_BADGES = [
  { label: "Tech", cls: "cb--1" },
  { label: "Foodies", cls: "cb--2" },
  { label: "Football Fans", cls: "cb--3" },
  { label: "Study Groups", cls: "cb--4" },
];

export function CommunitiesLanding({ onContinue }) {
  return (
    <section className="land-shell cn-page-enter" aria-label="Communities introduction">
      <div className="land-comm-card">
        <div className="land-comm-hero">
          {COMM_BADGES.map((b) => (
            <span key={b.label} className={`land-comm-badge ${b.cls}`}>
              {b.label}
            </span>
          ))}
          <div className="land-comm-avatar">
            <img
              src={SCENE_AVATARS.communityGroup}
              alt="Group of university students gathering around shared interests"
              width={216}
              height={216}
              loading="eager"
              decoding="async"
            />
          </div>
        </div>

        <div className="land-comm-copy">
          <h1>
            Find your <span className="land-comm-highlight">people</span>.
          </h1>
          <p>
            Join communities for tech, food, football and more — or start your own.
          </p>
        </div>

        <div className="land-dots" aria-hidden="true" style={{ justifyContent: "flex-start" }}>
          <span className="land-dot on" style={{ background: "#1E1B4B" }} />
          <span className="land-dot" />
          <span className="land-dot" />
        </div>

        <div className="land-comm-actions">
          <button type="button" className="land-comm-skip cn-press" onClick={onContinue}>
            Skip
          </button>
          <button type="button" className="land-comm-primary cn-press" onClick={onContinue}>
            <span>Explore communities</span>
            <span className="land-comm-arrow" aria-hidden="true">
              <Ic n="arrow" s={16} c="#fff" />
            </span>
          </button>
        </div>
      </div>
    </section>
  );
}
