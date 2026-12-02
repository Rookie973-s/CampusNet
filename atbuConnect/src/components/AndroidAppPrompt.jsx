import { useState, useEffect } from "react";
import BrandMark from "./BrandMark";
import Ic from "./Ic";
import { useUniversity } from "../university";
import { api } from "../api/client";

const DISMISS_KEY = "cn_apk_prompt_dismissed_at";
const DISMISS_DAYS = 7;

/**
 * Fallback Android APK download URL (overridden live by Django Admin → App Releases /api/app-version/).
 */
export const ANDROID_APK_URL =
  import.meta.env.VITE_ANDROID_APK_URL ||
  "https://github.com/Rookie973-s/campusnetwork-releases/releases/latest/download/campusnetwork.apk";

let _cachedApkUrl = null;
let _cachedAt = 0;
let _apkPromise = null;
const _listeners = new Set();

function _notifyApkUrl(url) {
  _listeners.forEach((fn) => {
    try { fn(url); } catch { /* ignore */ }
  });
}

export function fetchLiveApkUrl({ force = false } = {}) {
  const now = Date.now();
  if (!force && _cachedApkUrl && now - _cachedAt < 60000) {
    return Promise.resolve(_cachedApkUrl);
  }
  if (!_apkPromise) {
    _apkPromise = api
      .get("/app-version/", { auth: "none" })
      .then((d) => {
        const u = (d?.apk_url || "").trim();
        if (u) {
          _cachedApkUrl = u;
          _cachedAt = Date.now();
          _notifyApkUrl(u);
          return u;
        }
        return _cachedApkUrl || ANDROID_APK_URL;
      })
      .catch(() => _cachedApkUrl || ANDROID_APK_URL)
      .finally(() => {
        _apkPromise = null;
      });
  }
  return _apkPromise;
}

export function useLiveApkUrl() {
  const [url, setUrl] = useState(_cachedApkUrl || ANDROID_APK_URL);
  useEffect(() => {
    let alive = true;
    const onUpdate = (next) => { if (alive && next) setUrl(next); };
    _listeners.add(onUpdate);
    fetchLiveApkUrl().then(onUpdate);
    return () => {
      alive = false;
      _listeners.delete(onUpdate);
    };
  }, []);
  return url;
}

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
  const apkUrl = useLiveApkUrl();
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
          href={apkUrl}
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
