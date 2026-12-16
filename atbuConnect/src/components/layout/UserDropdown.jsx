import { useEffect, useRef } from 'react';
import { createPortal } from 'react-dom';
import T from '../../tokens';
import Ic from '../Ic';
import UserAvatar from '../ui/UserAvatar';
import VerifiedBadge from '../ui/VerifiedBadge';

/**
 * §12 Liquid / Gooey Frosted-Glass Site Header Dropdown (per DROPDOWN reference video):
 * - Grows fluidly out of the top-right avatar button with frosted liquid glass + transform/opacity animation
 * - Selecting an item morphs the navbar trigger into that item's icon (bell, users, chat, megaphone, settings)
 * - Sign Out returns the trigger to the avatar; closing without choosing leaves it unchanged
 * - Accessible focus management, ArrowUp/ArrowDown/Home/End navigation, Tab trap & Escape to close
 */
function UserDropdown({ user, unread = 0, activeIcon = null, onOpenNotifs, onNavigate, onLogout, onClose }) {
  const menuRef = useRef(null);
  const name = user?.name || "Account";
  const av = user?.av || (name[0] || "U").toUpperCase();
  const bg = user?.bg || T.gold;
  const subtitle = [user?.username ? `@${user.username}` : null, user?.dept].filter(Boolean).join(" · ") || user?.role || "";

  const items = [
    { ic: "users", l: "Communities", dest: "communities" },
    { ic: "chat", l: "Chats", dest: "chats" },
    { ic: "megaphone", l: "Place Ads", dest: "ads" },
    { ic: "settings", l: "Settings", dest: "profile-settings" },
  ];

  // Focus first item on mount + keyboard arrow navigation + focus trap + Esc close
  useEffect(() => {
    const root = menuRef.current;
    if (!root) return;
    const focusables = () => Array.from(root.querySelectorAll('button[role="menuitem"]'));
    const list = focusables();
    list[0]?.focus();

    const onKeyDown = (e) => {
      const els = focusables();
      if (!els.length) return;
      const idx = els.indexOf(document.activeElement);
      if (e.key === "Escape") {
        e.preventDefault();
        onClose && onClose();
      } else if (e.key === "ArrowDown") {
        e.preventDefault();
        els[(idx + 1 + els.length) % els.length]?.focus();
      } else if (e.key === "ArrowUp") {
        e.preventDefault();
        els[(idx - 1 + els.length) % els.length]?.focus();
      } else if (e.key === "Home") {
        e.preventDefault();
        els[0]?.focus();
      } else if (e.key === "End") {
        e.preventDefault();
        els[els.length - 1]?.focus();
      } else if (e.key === "Tab") {
        e.preventDefault();
        const next = e.shiftKey
          ? (idx - 1 + els.length) % els.length
          : (idx + 1) % els.length;
        els[next]?.focus();
      }
    };
    document.addEventListener("keydown", onKeyDown);
    return () => document.removeEventListener("keydown", onKeyDown);
  }, [onClose]);

  const content = (
    <>
      <div className="ud-backdrop" onClick={() => onClose && onClose()} aria-hidden="true" />
      <div
        ref={menuRef}
        className="ud-menu ud-menu--liquid"
        role="menu"
        aria-label="Account menu"
        onClick={(e) => e.stopPropagation()}
      >
        <div className="ud-head">
          <UserAvatar src={user?.avatarUrl} av={av} bg={bg} size={42} />
          <div style={{ minWidth: 0, flex: 1 }}>
            <div className="ud-name">
              <span style={{ overflow: "hidden", textOverflow: "ellipsis", whiteSpace: "nowrap" }}>{name}</span>
              {user?.isVerifiedStudent && <VerifiedBadge size={14} />}
            </div>
            <div className="ud-sub">{subtitle}</div>
          </div>
        </div>

        <div className="ud-list">
          {onOpenNotifs && (
            <button
              type="button"
              role="menuitem"
              className={`ud-item cn-press${activeIcon === "bell" ? " is-active" : ""}`}
              onClick={onOpenNotifs}
            >
              <span className="ud-ic-pill"><Ic n="bell" s={15} /></span>
              <span style={{ flex: 1, textAlign: "left" }}>Notifications</span>
              {unread > 0 && (
                <span style={{ background: "#EF4444", color: "#fff", borderRadius: 99, padding: "1px 7px", fontSize: 11, fontWeight: 800 }}>
                  {unread > 9 ? "9+" : unread}
                </span>
              )}
            </button>
          )}

          {items.map(({ ic, l, dest }) => (
            <button
              key={l}
              type="button"
              role="menuitem"
              className={`ud-item cn-press${activeIcon === ic ? " is-active" : ""}`}
              onClick={() => onNavigate(dest, ic)}
            >
              <span className="ud-ic-pill"><Ic n={ic} s={15} /></span>
              <span style={{ flex: 1, textAlign: "left" }}>{l}</span>
            </button>
          ))}

          <div style={{ height: 1, background: "var(--brd)", margin: "6px 8px" }} />
          <button type="button" role="menuitem" className="ud-item ud-item--danger cn-press" onClick={onLogout}>
            <span className="ud-ic-pill ud-ic-pill--danger"><Ic n="logout" s={15} c="#EF4444" /></span>
            <span>Sign Out</span>
          </button>
        </div>
      </div>
    </>
  );

  return typeof document !== "undefined" ? createPortal(content, document.body) : content;
}

export default UserDropdown;
