import { useEffect, useRef, useState } from "react";

/**
 * Centralised CampusNetwork (CNET) Motion Tokens & Helpers (§3 & Micro-Interaction System)
 * Animate transform & opacity only (grid-template-rows allowed for smooth expand/collapse).
 * Always honours prefers-reduced-motion.
 */
export const MOTION = Object.freeze({
  // Core duration scale
  fastMs: 120,
  baseMs: 220,
  slowMs: 500,
  // Tactile press & hover
  pressDownScale: 0.95,
  pressDownMs: 80,
  pressUpMs: 200,
  hoverLiftPx: 2,
  hoverMs: 150,
  // Route & modal transitions
  pageMs: 250,
  pageSlidePx: 14,
  modalInMs: 250,
  modalOutMs: 180,
  // Validation & feedback
  shakeMs: 300,
  shakePx: 6,
  msgPopMs: 220,
  // Scroll reveal
  revealMs: 500,
  revealSlidePx: 24,
  revealStaggerMs: 80,
  revealThreshold: 0.15,
  // Reduced motion
  reducedMs: 120,
  // Curves
  easeOut: "cubic-bezier(0.22, 1, 0.36, 1)",
  easeIn: "cubic-bezier(0.4, 0, 1, 1)",
  easeInOut: "cubic-bezier(0.65, 0, 0.35, 1)",
  spring: "cubic-bezier(0.34, 1.56, 0.64, 1)",
});

export function prefersReducedMotion() {
  if (typeof window === "undefined" || !window.matchMedia) return false;
  return window.matchMedia("(prefers-reduced-motion: reduce)").matches;
}

/**
 * Scroll-reveal hook (once only, 15% viewport entry, 24px -> 0, 500ms ease-out).
 * Returns [ref, visible].
 */
export function useScrollReveal({
  threshold = MOTION.revealThreshold,
  rootMargin = "0px 0px -16px 0px",
} = {}) {
  const ref = useRef(null);
  const [visible, setVisible] = useState(() => prefersReducedMotion());

  useEffect(() => {
    if (visible) return;
    const node = ref.current;
    if (!node || typeof IntersectionObserver === "undefined") {
      setVisible(true);
      return;
    }
    const io = new IntersectionObserver(
      (entries) => {
        for (const entry of entries) {
          if (entry.isIntersecting) {
            setVisible(true);
            io.unobserve(entry.target);
          }
        }
      },
      { threshold, rootMargin }
    );
    io.observe(node);
    return () => io.disconnect();
  }, [visible, threshold, rootMargin]);

  return [ref, visible];
}

/**
 * Global zero-dependency Scroll Reveal observer (IntersectionObserver + MutationObserver).
 * Automatically reveals [data-reveal], .fcard, .lib-card, .comm-card, .ad-card once
 * when 15% visible, staggering siblings by 80ms, without blocking input or causing CLS.
 */
const REVEAL_SELECTOR = "[data-reveal], .fcard, .lib-card, .comm-card, .ad-card";

export function initGlobalScrollReveal() {
  if (typeof window === "undefined" || typeof document === "undefined") return () => {};
  if (prefersReducedMotion() || typeof IntersectionObserver === "undefined") return () => {};

  const observed = new WeakSet();

  const io = new IntersectionObserver(
    (entries) => {
      let batchIndex = 0;
      for (const entry of entries) {
        if (!entry.isIntersecting) continue;
        const el = entry.target;
        const delay = Math.min(batchIndex, 5) * MOTION.revealStaggerMs;
        batchIndex += 1;
        el.style.setProperty("--cn-reveal-delay", `${delay}ms`);
        el.setAttribute("data-revealed", "1");
        io.unobserve(el);
      }
    },
    { threshold: MOTION.revealThreshold, rootMargin: "0px 0px -12px 0px" }
  );

  const scan = (root = document) => {
    const nodes = root.querySelectorAll ? root.querySelectorAll(REVEAL_SELECTOR) : [];
    const vh = window.innerHeight || 800;
    nodes.forEach((el) => {
      if (observed.has(el) || el.getAttribute("data-revealed") === "1") return;
      observed.add(el);
      const rect = el.getBoundingClientRect();
      // Elements already above or in the initial viewport reveal immediately with zero blank flash
      if (rect.top < vh * 0.96) {
        el.setAttribute("data-revealed", "1");
        return;
      }
      el.setAttribute("data-reveal-ready", "1");
      io.observe(el);
    });
  };

  scan(document);

  const mo = new MutationObserver((mutations) => {
    for (const m of mutations) {
      for (const node of m.addedNodes) {
        if (node.nodeType !== 1) continue;
        if (node.matches && node.matches(REVEAL_SELECTOR)) {
          scan(node.parentElement || document);
        } else if (node.querySelectorAll) {
          scan(node);
        }
      }
    }
  });

  if (document.body) {
    mo.observe(document.body, { childList: true, subtree: true });
  }

  return () => {
    io.disconnect();
    mo.disconnect();
  };
}

/**
 * Trigger a 300ms ±6px horizontal validation shake cleanly on a form/field.
 * Returns [shaking, triggerShake].
 */
export function useValidationShake() {
  const [shaking, setShaking] = useState(false);
  const timerRef = useRef(null);

  const triggerShake = () => {
    if (timerRef.current) clearTimeout(timerRef.current);
    setShaking(false);
    requestAnimationFrame(() => {
      setShaking(true);
      timerRef.current = setTimeout(() => setShaking(false), MOTION.shakeMs + 20);
    });
  };

  useEffect(() => () => {
    if (timerRef.current) clearTimeout(timerRef.current);
  }, []);

  return [shaking, triggerShake];
}
