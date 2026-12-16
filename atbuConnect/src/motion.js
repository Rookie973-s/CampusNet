import { useEffect, useRef, useState } from "react";

/**
 * Centralised CampusNetwork (CNET) Motion Tokens & Helpers (§3)
 * Animate transform & opacity only (grid-template-rows allowed for smooth expand/collapse).
 * Always honours prefers-reduced-motion.
 */
export const MOTION = Object.freeze({
  pressDownScale: 0.95,
  pressDownMs: 80,
  pressUpMs: 200,
  pageMs: 250,
  pageSlidePx: 14,
  modalInMs: 250,
  modalOutMs: 180,
  shakeMs: 300,
  shakePx: 6,
  revealMs: 350,
  revealSlidePx: 18,
  revealStaggerMs: 55,
  reducedMs: 120,
  easeOut: "cubic-bezier(0.22, 1, 0.36, 1)",
  easeInOut: "cubic-bezier(0.65, 0, 0.35, 1)",
});

export function prefersReducedMotion() {
  if (typeof window === "undefined" || !window.matchMedia) return false;
  return window.matchMedia("(prefers-reduced-motion: reduce)").matches;
}

/**
 * Scroll-reveal hook (once only, viewport entry, transform + opacity).
 * Returns [ref, visible].
 */
export function useScrollReveal({ threshold = 0.12, rootMargin = "0px 0px -24px 0px" } = {}) {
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
