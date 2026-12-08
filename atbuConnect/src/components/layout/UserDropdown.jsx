import { createPortal } from 'react-dom';
import T from '../../tokens';
import Ic from '../Ic';
import UserAvatar from '../ui/UserAvatar';
import VerifiedBadge from '../ui/VerifiedBadge';

/**
 * Top-right avatar dropdown (portaled to document.body so it NEVER hides under
 * hero headlines, faculty strips, or cards, and ALWAYS uses theme text contrast):
 */
function UserDropdown({ user, unread = 0, onOpenNotifs, onNavigate, onLogout, onClose }) {
  const name = user?.name || "Account";
  const av = user?.av || (name[0] || "U").toUpperCase();
  const bg = user?.bg || T.gold;
  const subtitle = [user?.username ? `@${user.username}` : null, user?.dept].filter(Boolean).join(" · ") || user?.role || "";

  const items = [
    { ic: "compass", l: "Communities", dest: "communities" },
    { ic: "chat", l: "Chats", dest: "chats" },
    { ic: "megaphone", l: "Place Ads", dest: "ads" },
    { ic: "settings", l: "Settings", dest: "profile-settings" },
  ];

  const content = (
    <>
      <div className="ud-backdrop" onClick={() => onClose && onClose()} aria-hidden="true" />
      <div className="ud-menu" role="menu" onClick={(e) => e.stopPropagation()}>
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

        {onOpenNotifs && (
          <button type="button" role="menuitem" className="ud-item ud-item--mob-notif" onClick={onOpenNotifs}>
            <Ic n="bell" s={15} c="var(--mut)" />
            <span style={{ flex: 1, textAlign: "left" }}>Notifications</span>
            {unread > 0 && (
              <span style={{ background: "#EF4444", color: "#fff", borderRadius: 99, padding: "1px 7px", fontSize: 11, fontWeight: 800 }}>
                {unread > 9 ? "9+" : unread}
              </span>
            )}
          </button>
        )}

        {items.map(({ ic, l, dest }) => (
          <button key={l} type="button" role="menuitem" className="ud-item" onClick={() => onNavigate(dest)}>
            <Ic n={ic} s={15} c="var(--mut)" />{l}
          </button>
        ))}

        <div style={{ height: 1, background: "var(--brd)", margin: "4px 0" }} />
        <button type="button" role="menuitem" className="ud-item ud-item--danger" onClick={onLogout}>
          <Ic n="logout" s={15} c="#EF4444" />Sign Out
        </button>
      </div>
    </>
  );

  return typeof document !== "undefined" ? createPortal(content, document.body) : content;
}

export default UserDropdown;
