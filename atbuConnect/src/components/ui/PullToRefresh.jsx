import { useEffect, useRef, useState } from "react";

const TRIGGER_PX = 76;
const MAX_PULL_PX = 122;
const HOLD_PX = 74;

/**
 * Antigravity-inspired Elastic Arch Pull-to-Refresh for CampusNetwork Web:
 * Pull down from top of scroll -> a smooth elastic bell curve rises around the
 * centered CampusNetwork logo; releasing past threshold softly pulses the logo
 * while reloading, then springs smoothly back.
 */
export default function PullToRefresh({ onRefresh, children, topOffset = 0, disabled = false }) {
  const [pull, setPull] = useState(0);
  const [refreshing, setRefreshing] = useState(false);
  const [armed, setArmed] = useState(false);

  const startY = useRef(0);
  const startX = useRef(0);
  const dragging = useRef(false);
  const lockedDir = useRef(null); // "y" | "x" | null
  const pullRef = useRef(0);
  const refreshingRef = useRef(false);
  const onRefreshRef = useRef(onRefresh);
  onRefreshRef.current = onRefresh;

  useEffect(() => {
    if (disabled) return undefined;

    const getScrollTop = (target) => {
      const top = Math.max(
        window.scrollY || 0,
        window.pageYOffset || 0,
        document.scrollingElement?.scrollTop || 0,
        document.documentElement?.scrollTop || 0,
        document.body?.scrollTop || 0,
      );
      if (top > 0) return top;
      let el = target && target.nodeType === 1 ? target : null;
      while (el && el !== document.body && el !== document.documentElement) {
        if (el.scrollTop > 0) return el.scrollTop;
        el = el.parentElement;
      }
      return 0;
    };

    const onTouchStart = (e) => {
      if (refreshingRef.current || e.touches.length !== 1) return;
      if (getScrollTop(e.target) > 1) {
        dragging.current = false;
        return;
      }
      // Ignore drags starting inside open modals/drawers or text inputs
      const target = e.target;
      if (target && target.closest?.(".overlay, .mob-drawer, input, textarea, select")) return;
      startY.current = e.touches[0].clientY;
      startX.current = e.touches[0].clientX;
      dragging.current = true;
      lockedDir.current = null;
    };

    const onTouchMove = (e) => {
      if (!dragging.current || refreshingRef.current || e.touches.length !== 1) return;
      // If the page scrolled at all, immediately yield to native scrolling!
      if (getScrollTop(e.target) > 1) {
        dragging.current = false;
        lockedDir.current = null;
        if (pullRef.current > 0) {
          pullRef.current = 0;
          setPull(0);
          setArmed(false);
        }
        return;
      }

      const dy = e.touches[0].clientY - startY.current;
      const dx = e.touches[0].clientX - startX.current;

      if (!lockedDir.current) {
        // Any upward swipe (scrolling down the feed) immediately yields to native scroll
        if (dy < -4) {
          lockedDir.current = "x";
          dragging.current = false;
          return;
        }
        if (Math.abs(dy) < 12 && Math.abs(dx) < 12) return;
        if (dy > 12 && Math.abs(dy) > Math.abs(dx) * 1.5 && getScrollTop(e.target) <= 1) {
          lockedDir.current = "y";
        } else {
          lockedDir.current = "x";
          dragging.current = false;
          return;
        }
      }

      if (lockedDir.current !== "y") return;
      if (dy <= 0) {
        // User reversed finger upward — release immediately so native scrolling works
        lockedDir.current = null;
        dragging.current = false;
        pullRef.current = 0;
        setPull(0);
        setArmed(false);
        return;
      }

      // Rubber-band resistance matching native mobile pull feel
      const damped = Math.min(MAX_PULL_PX, MAX_PULL_PX * (1 - Math.exp(-(dy - 10) / 160)));
      pullRef.current = damped;
      setPull(damped);
      setArmed(damped >= TRIGGER_PX);
      if (e.cancelable) e.preventDefault();
    };

    const onTouchEnd = async () => {
      if (!dragging.current) return;
      dragging.current = false;
      lockedDir.current = null;

      if (pullRef.current >= TRIGGER_PX && !refreshingRef.current) {
        refreshingRef.current = true;
        setRefreshing(true);
        setArmed(false);
        pullRef.current = HOLD_PX;
        setPull(HOLD_PX);
        try {
          await Promise.all([
            Promise.resolve(onRefreshRef.current?.()),
            new Promise((r) => setTimeout(r, 520)),
          ]);
        } catch {
          /* ignore */
        } finally {
          refreshingRef.current = false;
          setRefreshing(false);
          pullRef.current = 0;
          setPull(0);
        }
      } else {
        pullRef.current = 0;
        setPull(0);
        setArmed(false);
      }
    };

    window.addEventListener("touchstart", onTouchStart, { passive: true });
    window.addEventListener("touchmove", onTouchMove, { passive: false });
    window.addEventListener("touchend", onTouchEnd, { passive: true });
    window.addEventListener("touchcancel", onTouchEnd, { passive: true });
    return () => {
      window.removeEventListener("touchstart", onTouchStart);
      window.removeEventListener("touchmove", onTouchMove);
      window.removeEventListener("touchend", onTouchEnd);
      window.removeEventListener("touchcancel", onTouchEnd);
    };
  }, [disabled]);

  const active = pull > 1.5 || refreshing;
  const progress = Math.min(1, pull / TRIGGER_PX);
  const archH = Math.max(0, Math.round(pull * 0.9));
  const baseY = archH + 10;
  const peakY = 4;

  // Smooth bell curve peaking around center (viewBox 0 0 400 baseY+8)
  const midX = 200;
  const sh = 108;
  const pathD = `M 0 ${baseY} L ${midX - sh} ${baseY} C ${midX - sh * 0.42} ${baseY}, ${midX - sh * 0.28} ${peakY}, ${midX} ${peakY} C ${midX + sh * 0.28} ${peakY}, ${midX + sh * 0.42} ${baseY}, ${midX + sh} ${baseY} L 400 ${baseY}`;

  return (
    <div style={{ position: "relative", width: "100%" }}>
      {active && (
        <div
          aria-live="polite"
          aria-label={refreshing ? "Refreshing..." : "Pull to refresh"}
          style={{
            position: "fixed",
            top: `calc(env(safe-area-inset-top, 0px) + ${topOffset}px)`,
            left: 0,
            right: 0,
            height: baseY + 14,
            zIndex: 940,
            pointerEvents: "none",
            display: "flex",
            justifyContent: "center",
            alignItems: "flex-start",
            overflow: "visible",
          }}
        >
          <svg
            viewBox={`0 0 400 ${baseY + 10}`}
            preserveAspectRatio="none"
            style={{
              position: "absolute",
              inset: 0,
              width: "100%",
              height: baseY + 10,
              overflow: "visible",
            }}
            aria-hidden="true"
          >
            <defs>
              <linearGradient id="cn-ptr-stroke" x1="0%" y1="0%" x2="100%" y2="0%">
                <stop offset="0%" stopColor="var(--accent)" stopOpacity="0" />
                <stop offset="22%" stopColor="var(--accent)" stopOpacity={armed || refreshing ? "0.55" : "0.28"} />
                <stop offset="50%" stopColor="var(--accent)" stopOpacity={armed || refreshing ? "0.9" : "0.48"} />
                <stop offset="78%" stopColor="var(--accent)" stopOpacity={armed || refreshing ? "0.55" : "0.28"} />
                <stop offset="100%" stopColor="var(--accent)" stopOpacity="0" />
              </linearGradient>
              <radialGradient id="cn-ptr-glow" cx="50%" cy="35%" r="36%">
                <stop offset="0%" stopColor="var(--accent)" stopOpacity={refreshing ? "0.30" : armed ? "0.22" : "0.10"} />
                <stop offset="100%" stopColor="var(--accent)" stopOpacity="0" />
              </radialGradient>
            </defs>
            <path d={`${pathD} L 400 ${baseY + 4} L 0 ${baseY + 4} Z`} fill="url(#cn-ptr-glow)" />
            <path d={pathD} fill="none" stroke="url(#cn-ptr-stroke)" strokeWidth="1.6" strokeLinecap="round" />
          </svg>

          <div
            className={refreshing ? "cn-ptr-logo cn-ptr-logo--spin" : "cn-ptr-logo"}
            style={{
              position: "relative",
              marginTop: Math.max(8, archH * 0.28),
              width: 44,
              height: 44,
              borderRadius: "50%",
              display: "flex",
              alignItems: "center",
              justifyContent: "center",
              opacity: refreshing ? 1 : Math.min(1, progress * 1.4),
              transform: `scale(${refreshing ? 1 : 0.45 + 0.58 * progress})`,
              transition: dragging.current ? "none" : "transform .24s cubic-bezier(.22,1,.36,1), opacity .2s ease",
              filter: armed || refreshing ? "drop-shadow(0 0 12px rgba(59,130,246,.52))" : "none",
            }}
          >
            <img
              src="/cenet-logo.png"
              alt=""
              width={40}
              height={40}
              style={{ width: 40, height: 40, objectFit: "contain", display: "block" }}
            />
          </div>
        </div>
      )}

      <div
        style={{
          transform: pull > 0.5 ? `translate3d(0, ${Math.round(pull * 0.62)}px, 0)` : undefined,
          transition: dragging.current ? "none" : "transform .28s cubic-bezier(.22,1,.36,1)",
          willChange: active ? "transform" : undefined,
        }}
      >
        {children}
      </div>
    </div>
  );
}
