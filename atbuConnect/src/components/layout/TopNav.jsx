import { useEffect, useRef, useState } from 'react';
import BrandMark from '../BrandMark';
import Ic from '../Ic';
import UserAvatar from '../ui/UserAvatar';
import NotifDropdown from './NotifDropdown';
import UserDropdown from './UserDropdown';
import { HamburgerIcon } from './MobileDrawer';
import { useI18n } from '../../i18n';
import { useUniversity } from '../../university';

export const NAV_ITEMS = [
  { page: "home", labelKey: "nav.home" },
  { page: "feed", labelKey: "nav.feed" },
  { page: "media", labelKey: "nav.library" },
  { page: "sug", labelKey: "nav.sug" },
  { page: "profile", labelKey: "nav.me", needsAuth: true },
];

export default function TopNav({
  variant = "bar", page, onNav, user, onLogin, onRegister, onLogout, onSwitchUniversity,
  theme, toggleTheme, notifs, unread, onMarkAll, onMarkOne, onClearAll, drawerOpen, onToggleDrawer, search,
}) {
  const { t } = useI18n();
  const { uni } = useUniversity();
  const [notifOpen, setNotifOpen] = useState(false);
  const [userOpen, setUserOpen] = useState(false);
  const [activeMenuIcon, setActiveMenuIcon] = useState(null); // §12 icon morph: bell | users | chat | megaphone | settings | null (avatar)
  const [hidden, setHidden] = useState(false);
  const wrap = useRef(null);
  const avatarTriggerRef = useRef(null);
  const lastY = useRef(0);

  // Return navbar icon to avatar when user signs out
  useEffect(() => {
    if (!user) setActiveMenuIcon(null);
  }, [user]);

  useEffect(() => {
    if (variant !== "bar") { setHidden(false); return; }
    let ticking = false;
    const onScroll = () => {
      if (ticking) return;
      ticking = true;
      window.requestAnimationFrame(() => {
        const y = window.scrollY || 0;
        const delta = y - lastY.current;
        if (y < 56 || notifOpen || userOpen || drawerOpen) setHidden(false);
        else if (delta > 8) setHidden(true);
        else if (delta < -8) setHidden(false);
        lastY.current = y;
        ticking = false;
      });
    };
    window.addEventListener("scroll", onScroll, { passive: true });
    return () => window.removeEventListener("scroll", onScroll);
  }, [variant, notifOpen, userOpen, drawerOpen]);

  useEffect(() => {
    const esc = (e) => { if (e.key === "Escape") { setNotifOpen(false); setUserOpen(false); } };
    document.addEventListener("keydown", esc);
    return () => { document.removeEventListener("keydown", esc); };
  }, []);

  const go = (item) => {
    if (item.needsAuth && !user) { onLogin(); return; }
    onNav(item.page);
  };

  const isGuestBar = !user && variant === "bar";

  return (
    <header className={`tn tn--${variant}${variant === "bar" && hidden ? " tn--hidden" : ""}`} ref={wrap}>
      <div style={{ display: "flex", alignItems: "center", gap: 8, flexShrink: 0 }}>
        {!isGuestBar && (
          <button type="button" className="tn-brand" onClick={() => onNav("home")} aria-label={`CampusNetwork (${uni.shortName}) — home`}>
            <BrandMark size={44} />
            <span className="tn-brand-text">Campus<b>Network</b></span>
          </button>
        )}
        <button
          type="button"
          className="tn-uni-pill"
          onClick={() => onSwitchUniversity && onSwitchUniversity()}
          title={user && !user.isOgAdmin ? `${uni.name}` : `Switch university (currently ${uni.name})`}
        >
          <Ic n="cap" s={12} c="#fff" />
          <span>{uni.shortName}</span>
        </button>
      </div>

      <nav className="tn-links" aria-label="Primary">
        {NAV_ITEMS.map((it) => (
          <button key={it.page} type="button" className={`tn-link${page === it.page ? " on" : ""}`}
            aria-current={page === it.page ? "page" : undefined} onClick={() => go(it)}>
            {t(it.labelKey)}
          </button>
        ))}
      </nav>

      <div className="tn-actions">
        {!user && !isGuestBar && (
          <div className="tn-auth tn-auth--desktop">
            <button type="button" className="tn-btn tn-btn--join cn-press" onClick={onLogin}>{t("nav.login") || "Sign In"}</button>
          </div>
        )}
        {!user && !isGuestBar && (
          <div className="tn-auth tn-auth--mobile">
            <button type="button" className="tn-btn tn-btn--join tn-mob-auth cn-press" onClick={onLogin}>
              {t("nav.login") || "Sign In"}
            </button>
          </div>
        )}

        <div className="tn-right-cluster">
          {search}
          <button type="button" className="tn-ib tn-theme-btn" onClick={toggleTheme}
            aria-label={theme === "dark" ? t("nav.lightMode") : t("nav.darkMode")} title="Toggle theme">
            <Ic n={theme === "dark" ? "sun" : "moon"} s={17} />
          </button>

          {user && (
            <div className="tn-pop tn-notif-wrap">
              <button type="button" className="tn-ib tn-notif-btn"
                aria-label={unread > 0 ? t("nav.notificationsUnread", { n: unread }) : t("nav.notifications")}
                onClick={() => { setNotifOpen(false); setUserOpen(false); onNav("notifications"); }}>
                <Ic n="bell" s={17} />
                {unread > 0 && <span className="tn-badge" aria-hidden="true">{unread > 9 ? "9+" : unread}</span>}
              </button>
              {notifOpen && (
                <NotifDropdown
                  notifs={notifs}
                  onMarkAll={onMarkAll}
                  onMarkOne={onMarkOne}
                  onClearAll={onClearAll}
                  onClose={() => setNotifOpen(false)}
                />
              )}
            </div>
          )}

          {user && (
            <div className="tn-pop tn-desktop-user-pop">
              <button
                ref={avatarTriggerRef}
                type="button"
                className={`tn-avatar tn-avatar--liquid${userOpen ? " is-open" : ""}${activeMenuIcon ? " is-morphed" : ""}`}
                aria-haspopup="menu"
                aria-expanded={userOpen}
                aria-label={t("nav.account")}
                onClick={() => { setUserOpen((p) => !p); setNotifOpen(false); }}
                style={{ padding: 0, overflow: "visible", position: "relative", display: "flex", alignItems: "center", justifyContent: "center" }}
              >
                <span key={activeMenuIcon || "avatar"} className="tn-morph-slot">
                  {activeMenuIcon ? (
                    <span className="tn-morphed-circle">
                      <Ic n={activeMenuIcon} s={19} c="#ffffff" />
                    </span>
                  ) : (
                    <UserAvatar src={user.avatarUrl} av={user.av || (user.name || "?")[0]} bg={user.bg} size={40} border="none" />
                  )}
                </span>
                {unread > 0 && <span className="tn-badge tn-avatar-badge" aria-hidden="true">{unread > 9 ? "9+" : unread}</span>}
              </button>
              {userOpen && (
                <UserDropdown
                  user={user}
                  unread={unread}
                  activeIcon={activeMenuIcon}
                  triggerRef={avatarTriggerRef}
                  onOpenNotifs={() => { setActiveMenuIcon("bell"); setUserOpen(false); onNav("notifications"); }}
                  onNavigate={(dest, iconName) => { if (iconName) setActiveMenuIcon(iconName); onNav(dest); setUserOpen(false); }}
                  onLogout={() => { setActiveMenuIcon(null); onLogout(); setUserOpen(false); }}
                  onClose={() => { setUserOpen(false); avatarTriggerRef.current?.focus(); }}
                />
              )}
            </div>
          )}

          {/* Guest desktop User icon so guests can open account/sign-in cleanly without crowded Login pill */}
          {isGuestBar && (
            <button
              type="button"
              className="tn-avatar tn-avatar--liquid tn-desktop-user-pop"
              onClick={onLogin}
              aria-label="Sign in"
              title="Sign in"
              style={{ padding: 0, overflow: "visible", position: "relative", display: "flex", alignItems: "center", justifyContent: "center" }}
            >
              <span className="tn-morphed-circle" style={{ background: "rgba(255,255,255,0.16)" }}>
                <Ic n="user" s={19} c="#ffffff" />
              </span>
            </button>
          )}

          {/* Mobile/Tablet menu trigger: Avatar replaces old hamburger icon with liquid morph feel */}
          <button
            type="button"
            className={`tn-avatar tn-avatar--liquid tn-burger-avatar${drawerOpen ? " is-open" : ""}`}
            onClick={onToggleDrawer}
            aria-label={drawerOpen ? t("nav.closeMenu") : t("nav.openMenu")}
            aria-expanded={!!drawerOpen}
            style={{ padding: 0, overflow: "visible", position: "relative", alignItems: "center", justifyContent: "center" }}
          >
            <span className="tn-morph-slot">
              {drawerOpen ? (
                <span className="tn-morphed-circle">
                  <Ic n="x" s={18} c="#ffffff" stroke={2.4} />
                </span>
              ) : user ? (
                <UserAvatar src={user.avatarUrl} av={user.av || (user.name || "?")[0]} bg={user.bg} size={40} border="none" />
              ) : (
                <span className="tn-morphed-circle" style={{ background: "rgba(255,255,255,0.14)" }}>
                  <Ic n="user" s={19} c="#ffffff" />
                </span>
              )}
            </span>
            {user && unread > 0 && <span className="tn-badge" aria-hidden="true">{unread > 9 ? "9+" : unread}</span>}
          </button>
        </div>
      </div>
    </header>
  );
}
