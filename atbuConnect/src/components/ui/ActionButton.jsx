import { useEffect, useRef, useState } from "react";
import { MOTION } from "../../motion";

/**
 * Shared Fluid ActionButton (§3 & §13 — matches BEHAVIOR reference video):
 * - Press compresses smoothly (scale 0.95 / 80ms)
 * - In-flight state morphs into a fluid luminous sheen ("Processing..." / loadingLabel) and disables double-submit
 * - On completion resolves into animated check success state then settles cleanly
 * - On error triggers validation shake (±6px / 300ms)
 *
 * Works both as controlled (`status="idle"|"loading"|"success"|"error"` or `loading={bool}`)
 * and auto-managed async (`onClick={async () => ...}`).
 */
export default function ActionButton({
  children,
  onClick,
  type = "button",
  variant = "primary", // primary | dark | secondary | danger
  loading = false,
  status: controlledStatus,
  loadingLabel = "Processing…",
  successLabel = "Done",
  disabled = false,
  fullWidth = false,
  className = "",
  style,
  ariaLabel,
  ...rest
}) {
  const [internalStatus, setInternalStatus] = useState("idle");
  const timerRef = useRef(null);

  useEffect(() => () => {
    if (timerRef.current) clearTimeout(timerRef.current);
  }, []);

  const effectiveStatus = controlledStatus || (loading ? "loading" : internalStatus);
  const isBusy = effectiveStatus === "loading";
  const isSuccess = effectiveStatus === "success";
  const isError = effectiveStatus === "error";

  const handleClick = async (e) => {
    if (disabled || isBusy) {
      e.preventDefault();
      return;
    }
    if (!onClick) return;
    const maybePromise = onClick(e);
    if (maybePromise && typeof maybePromise.then === "function" && !controlledStatus) {
      setInternalStatus("loading");
      try {
        const result = await maybePromise;
        if (result === false) {
          setInternalStatus("error");
          timerRef.current = setTimeout(() => setInternalStatus("idle"), MOTION.shakeMs + 60);
          return;
        }
        setInternalStatus("success");
        timerRef.current = setTimeout(() => setInternalStatus("idle"), 950);
      } catch {
        setInternalStatus("error");
        timerRef.current = setTimeout(() => setInternalStatus("idle"), MOTION.shakeMs + 60);
      }
    }
  };

  return (
    <button
      type={type}
      disabled={disabled || isBusy}
      aria-busy={isBusy || undefined}
      aria-label={ariaLabel}
      onClick={handleClick}
      className={[
        "cn-action-btn",
        `cn-action-btn--${variant}`,
        isBusy ? "is-loading" : "",
        isSuccess ? "is-success" : "",
        isError ? "cn-shake" : "",
        className,
      ]
        .filter(Boolean)
        .join(" ")}
      style={{
        width: fullWidth ? "100%" : undefined,
        ...style,
      }}
      {...rest}
    >
      {isBusy && <span className="cn-action-btn__sheen" aria-hidden="true" />}
      <span className="cn-action-btn__label">
        {isBusy ? (
          <>
            <span className="cn-action-btn__orb" aria-hidden="true" />
            <span>{loadingLabel}</span>
          </>
        ) : isSuccess ? (
          <>
            <span className="cn-action-btn__check" aria-hidden="true">
              <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="3" strokeLinecap="round" strokeLinejoin="round">
                <polyline points="20 6 9 17 4 12" />
              </svg>
            </span>
            <span>{successLabel}</span>
          </>
        ) : (
          children
        )}
      </span>
    </button>
  );
}
