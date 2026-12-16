import { useEffect, useState } from "react";
import { normalizeMediaUrl } from "../../api/client";

/** Centralised Avatar size scale (§2) */
export const AVATAR_SIZES = Object.freeze({
  xs: 24,
  sm: 32,
  md: 40,
  lg: 56,
  xl: 84,
});

/** Soft-3D student avatar scene assets (optimised WebP, shared with Flutter) */
export const SCENE_AVATARS = Object.freeze({
  wave: "/avatars/avatar-student-wave.webp",
  glasses: "/avatars/avatar-student-glasses.webp",
  female: "/avatars/avatar-student-female.webp",
  books: "/avatars/avatar-student-books.webp",
  sug: "/avatars/avatar-sug-official.webp",
  communityGroup: "/avatars/avatar-community-group.webp",
});

function resolveSize(size) {
  if (typeof size === "number") return size;
  return AVATAR_SIZES[size] || AVATAR_SIZES.md;
}

function getInitials(av, name) {
  const raw = (av && av !== "?" ? String(av) : String(name || "")).trim();
  if (!raw) return "";
  const parts = raw.split(/\s+/).filter(Boolean);
  if (parts.length >= 2) return (parts[0][0] + parts[1][0]).toUpperCase();
  return raw.slice(0, 2).toUpperCase();
}

/**
 * Shared Avatar component (§2):
 * - Sizes: xs (24), sm (32), md (40), lg (56), xl (84) or explicit pixel number
 * - Optional ring (`ring`, `ringColor`)
 * - Clean initials fallback (or soft user silhouette if no name/initials available)
 * - Lazy-loaded with explicit width/height to prevent layout shift
 *
 * Backward compatible with all existing `<UserAvatar src av bg size online border style alt />` calls.
 */
export function Avatar({
  src,
  av = "?",
  name = "",
  bg = "#3B82F6",
  size = "md",
  online = false,
  ring = false,
  ringColor = "var(--uni-accent, #3B82F6)",
  border = "2px solid var(--surf)",
  lazy = true,
  style,
  className = "",
  alt = "",
}) {
  const px = resolveSize(size);
  const safeSrc = src && String(src).startsWith("/avatars/") ? src : normalizeMediaUrl(src);
  const [failed, setFailed] = useState(false);
  useEffect(() => { setFailed(false); }, [safeSrc]);

  const initials = getInitials(av, name);
  const ringShadow = ring
    ? `0 0 0 2.5px var(--surf, #fff), 0 0 0 4.5px ${ringColor}`
    : undefined;

  return (
    <span
      className={`cn-avatar ${className}`.trim()}
      style={{
        position: "relative",
        display: "inline-flex",
        alignItems: "center",
        justifyContent: "center",
        width: px,
        height: px,
        minWidth: px,
        minHeight: px,
        borderRadius: "50%",
        background: bg,
        color: "#fff",
        fontWeight: 800,
        fontSize: Math.max(10, Math.round(px * 0.36)),
        letterSpacing: "-0.02em",
        flexShrink: 0,
        border,
        boxShadow: ringShadow,
        overflow: "visible",
        ...style,
      }}
    >
      {safeSrc && !failed ? (
        <img
          src={safeSrc}
          alt={alt || name || ""}
          width={px}
          height={px}
          loading={lazy ? "lazy" : "eager"}
          decoding="async"
          onError={() => setFailed(true)}
          style={{
            width: "100%",
            height: "100%",
            borderRadius: "50%",
            objectFit: "cover",
            display: "block",
          }}
        />
      ) : initials ? (
        <span aria-hidden="true" style={{ lineHeight: 1, userSelect: "none" }}>
          {initials}
        </span>
      ) : (
        <svg
          viewBox="0 0 24 24"
          width={Math.round(px * 0.6)}
          height={Math.round(px * 0.6)}
          fill="rgba(255,255,255,0.92)"
          aria-hidden="true"
          style={{ display: "block" }}
        >
          <path d="M12 12c2.76 0 5-2.24 5-5s-2.24-5-5-5-5 2.24-5 5 2.24 5 5 5zm0 2.2c-3.87 0-7 2.02-7 4.5V20c0 .55.45 1 1 1h12c.55 0 1-.45 1-1v-1.3c0-2.48-3.13-4.5-7-4.5z" />
        </svg>
      )}
      {online && (
        <span
          aria-label="Online"
          style={{
            position: "absolute",
            bottom: 0,
            right: 0,
            width: Math.max(9, Math.round(px * 0.25)),
            height: Math.max(9, Math.round(px * 0.25)),
            background: "#10B981",
            borderRadius: "50%",
            border: "2px solid var(--surf)",
          }}
        />
      )}
    </span>
  );
}

/**
 * Overlapping avatar stack for member counts (Channel Head §10) & landing clusters.
 */
export function AvatarStack({ items = [], size = "xs", max = 4, overlap = -8, ring = false }) {
  const shown = items.slice(0, max);
  const px = resolveSize(size);
  return (
    <span style={{ display: "inline-flex", alignItems: "center", flexShrink: 0 }}>
      {shown.map((item, idx) => (
        <span
          key={item.id || item.username || idx}
          style={{ marginLeft: idx === 0 ? 0 : overlap, zIndex: shown.length - idx, display: "inline-flex" }}
        >
          <Avatar
            src={item.avatarUrl || item.avatar_url || item.src}
            av={item.av}
            name={item.name || item.display_name || item.username}
            bg={item.bg || item.avatar_bg || "#3B82F6"}
            size={px}
            ring={ring}
            border="2px solid var(--surf, #fff)"
            alt={item.name || ""}
          />
        </span>
      ))}
    </span>
  );
}

/**
 * Illustrated soft-3D character avatar used in onboarding, Sign-In, SUG, Library & Communities scenes.
 */
export function IllustratedAvatar({
  variant = "wave",
  size = 96,
  discBg = "#FCE7F3",
  ring = false,
  alt = "",
  lazy = false,
  style,
  className = "",
}) {
  const src = SCENE_AVATARS[variant] || SCENE_AVATARS.wave;
  return (
    <span
      className={`cn-scene-avatar ${className}`.trim()}
      style={{
        display: "inline-flex",
        alignItems: "center",
        justifyContent: "center",
        width: size,
        height: size,
        borderRadius: "50%",
        background: discBg,
        overflow: "hidden",
        flexShrink: 0,
        boxShadow: ring
          ? "0 0 0 3px rgba(255,255,255,0.22), 0 14px 32px rgba(0,0,0,0.24)"
          : "0 12px 28px rgba(0,0,0,0.16)",
        ...style,
      }}
    >
      <img
        src={src}
        alt={alt}
        width={size}
        height={size}
        loading={lazy ? "lazy" : "eager"}
        decoding="async"
        style={{ width: "100%", height: "100%", objectFit: "cover", display: "block" }}
      />
    </span>
  );
}

export default Avatar;
