import { useState, useEffect } from "react";
import BrandMark from "./BrandMark";
import Ic from "./Ic";
import { useUniversity } from "../university";

const DISMISS_KEY = "cn_apk_prompt_dismissed_at";
const DISMISS_DAYS = 7;

/**
 * Configurable Android APK download URL.
 * Override anytime via VITE_ANDROID_APK_URL in Vercel Environment Variables,
 * or publish `campusnetwork.apk` as a release asset on GitHub Releases.
 */
export const ANDROID_APK_URL =
  import.meta.env.VITE_ANDROID_APK_URL ||
  "https://github.com/Rookie973-s/CampusNet/releases/latest/download/campusnetwork.apk";

function isAndroidMobileBrowser() {
  if (typeof navigator === "undefined") return false;
  const ua = navigator.userAgent || "";
  const isAndroid = /\bAndroid\b/i.test(ua);
  const isStandalone =
    window.matchMedia?.("(display-mode: standalone)").matches ||
    window.navigator.standalone === true;
  return isAndroid && !isStandalone;
}

function wasRecentlyDismissed() {
  try {
    const raw = localStorage.getItem(DISMISS_KEY);
    if (!raw) return false;
    const ts = Number(raw);
    return Number.isFinite(ts) && Date.now() - ts < DISMISS_DAYS * 86400000;
  } catch {
    return false;
  }
}

/**
 * Sleek, non-intrusive dismissible prompt shown ONLY to Android mobile web visitors
 * so they can download and install the native CampusNetwork Android APK in one tap.
 */
export default function AndroidAppPrompt() {
  const { uni } = useUniversity();
  const [visible, setVisible] = useState(false);

  useEffect(() => {
    if (!isAndroidMobileBrowser() || wasRecentlyDismissed()) return;
    const timer = setTimeout(() => setVisible(true), 2200);
    return () => clearTimeout(timer);
  }, []);

  if (!visible) return null;

  const dismiss = () => {
    try {
      localStorage.setItem(DISMISS_KEY, String(Date.now()));
    } catch { /* ignore */ }
    setVisible(false);
  };

  return (
    <aside className="apk-prompt fu" role="region" aria-label="Download CampusNetwork Android App">
      <div className="apk-prompt-ico">
        <BrandMark size={38} bare />
      </div>
      <div className="apk-prompt-copy">
        <strong>Get the CampusNetwork App</strong>
        <span>Faster {uni.shortName} feeds, instant alerts &amp; PDF library on Android.</span>
      </div>
      <div className="apk-prompt-acts">
        <a
          href={ANDROID_APK_URL}
          target="_blank"
          rel="noopener noreferrer"
          className="apk-prompt-dl"
          onClick={dismiss}
        >
          Download APK
        </a>
        <button type="button" className="apk-prompt-x" onClick={dismiss} aria-label="Dismiss app prompt">
          <Ic n="x" s={15} />
        </button>
      </div>
    </aside>
  );
}
