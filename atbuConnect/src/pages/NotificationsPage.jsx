import { useState } from "react";
import { useNavigate } from "react-router-dom";
import Ic from "../components/Ic";
import PullToRefresh from "../components/ui/PullToRefresh";
import T from "../tokens";
import useSeo from "../hooks/useSeo";

const TYPE_STYLE = {
  like: { icon: "heart", bg: "rgba(239,68,68,.14)", c: "#EF4444" },
  follow: { icon: "userPlus", bg: "rgba(59,130,246,.14)", c: "#3B82F6" },
  mention: { icon: "at", bg: "rgba(139,92,246,.15)", c: "#8B5CF6" },
  answer: { icon: "msg", bg: "rgba(16,185,129,.15)", c: "#10B981" },
  comment: { icon: "msg", bg: "rgba(16,185,129,.15)", c: "#10B981" },
  welcome: { icon: "cap", bg: "rgba(245,158,11,.15)", c: "#F59E0B" },
  staff: { icon: "shield", bg: "rgba(59,130,246,.15)", c: "#2563EB" },
  class_rep: { icon: "file", bg: "rgba(16,185,129,.15)", c: "#059669" },
  verification: { icon: "check", bg: "rgba(16,185,129,.15)", c: "#10B981" },
  community: { icon: "compass", bg: "rgba(99,102,241,.15)", c: "#6366F1" },
  chat: { icon: "chat", bg: "rgba(14,165,233,.15)", c: "#0EA5E9" },
  followed_post: { icon: "feed", bg: "rgba(59,130,246,.15)", c: "#3B82F6" },
  system: { icon: "bell", bg: "rgba(100,116,139,.15)", c: "var(--mut)" },
};

export default function NotificationsPage({ user, notifs = [], onLogin, onMarkAll, onMarkOne, onClearAll, onRefresh }) {
  const navigate = useNavigate();
  const [tab, setTab] = useState("all"); // all | unread

  useSeo({
    title: "Notifications — CampusNetwork (Cenet)",
    description: "View your CampusNetwork notifications, replies, likes, mentions, and community updates.",
  });

  if (!user) {
    return (
      <div className="comm-page" style={{ maxWidth: 680, margin: "0 auto", padding: "32px 16px" }}>
        <div className="raised" style={{ padding: "40px 24px", textAlign: "center" }}>
          <div style={{ width: 56, height: 56, borderRadius: "50%", background: "var(--surfH)", display: "flex", alignItems: "center", justifyContent: "center", margin: "0 auto 14px" }}>
            <Ic n="bell" s={24} c="var(--accent)" />
          </div>
          <h1 style={{ fontSize: 22, marginBottom: 8 }}>Notifications</h1>
          <p style={{ color: "var(--mut)", fontSize: 14, marginBottom: 20 }}>
            Sign in to view replies, likes, mentions, and updates from your campus communities.
          </p>
          <button type="button" className="btn-p cn-press" onClick={() => onLogin && onLogin()}>
            Sign In
          </button>
        </div>
      </div>
    );
  }

  const unreadCount = notifs.filter((n) => n.unread).length;
  const shown = tab === "unread" ? notifs.filter((n) => n.unread) : notifs;

  const openNotif = (n) => {
    if (n.unread && onMarkOne) onMarkOne(n.id);
    if (n.link && n.link.startsWith("/")) {
      navigate(n.link);
    }
  };

  return (
    <PullToRefresh topOffset={60} onRefresh={onRefresh}>
    <div className="comm-page" style={{ maxWidth: 740, margin: "0 auto", padding: "20px 16px 72px" }}>
      <header style={{ display: "flex", alignItems: "center", justifyContent: "space-between", gap: 12, marginBottom: 18, flexWrap: "wrap" }}>
        <div style={{ display: "flex", alignItems: "center", gap: 10 }}>
          <button
            type="button"
            className="tn-ib cn-press"
            onClick={() => navigate(-1)}
            aria-label="Go back"
            style={{ width: 40, height: 40, borderRadius: "50%", background: "var(--surf)", color: "var(--txt)", border: "1px solid var(--brd)" }}
          >
            <Ic n="arrowL" s={17} />
          </button>
          <div>
            <h1 style={{ fontSize: 22, fontWeight: 800, display: "flex", alignItems: "center", gap: 8, margin: 0 }}>
              <span>Notifications</span>
              {unreadCount > 0 && (
                <span style={{ background: T.error, color: "#fff", borderRadius: 999, padding: "2px 9px", fontSize: 12, fontWeight: 800 }}>
                  {unreadCount}
                </span>
              )}
            </h1>
            <p style={{ fontSize: 12.5, color: "var(--mut)", margin: "2px 0 0" }}>
              Replies, likes, mentions &amp; community alerts
            </p>
          </div>
        </div>

        <div style={{ display: "flex", alignItems: "center", gap: 8 }}>
          {onRefresh && (
            <button
              type="button"
              className="btn-g cn-press"
              onClick={onRefresh}
              style={{ padding: "8px 12px", fontSize: 12.5 }}
            >
              Refresh
            </button>
          )}
          {unreadCount > 0 && onMarkAll && (
            <button
              type="button"
              className="btn-g cn-press"
              onClick={onMarkAll}
              style={{ padding: "8px 12px", fontSize: 12.5, color: "var(--accent)", fontWeight: 700 }}
            >
              Mark all read
            </button>
          )}
          {notifs.length > 0 && onClearAll && (
            <button
              type="button"
              className="btn-g cn-press"
              onClick={() => {
                if (window.confirm("Delete all notifications?")) onClearAll();
              }}
              style={{ padding: "8px 12px", fontSize: 12.5, color: "#EF4444", fontWeight: 700 }}
            >
              Clear all
            </button>
          )}
        </div>
      </header>

      {/* Filter pills: All / Unread */}
      <div style={{ display: "flex", gap: 8, marginBottom: 16 }}>
        {[
          { id: "all", label: `All (${notifs.length})` },
          { id: "unread", label: `Unread (${unreadCount})` },
        ].map((item) => (
          <button
            key={item.id}
            type="button"
            className="cn-press"
            onClick={() => setTab(item.id)}
            style={{
              padding: "8px 16px",
              borderRadius: 999,
              border: tab === item.id ? "none" : "1px solid var(--brd)",
              background: tab === item.id ? "var(--accent)" : "var(--surf)",
              color: tab === item.id ? "#fff" : "var(--mut)",
              fontWeight: 700,
              fontSize: 13,
              cursor: "pointer",
            }}
          >
            {item.label}
          </button>
        ))}
      </div>

      {/* Notification list */}
      {shown.length === 0 ? (
        <div className="raised" style={{ padding: "48px 24px", textAlign: "center" }}>
          <div style={{ width: 54, height: 54, borderRadius: "50%", background: "var(--surfH)", display: "flex", alignItems: "center", justifyContent: "center", margin: "0 auto 12px" }}>
            <Ic n="bell" s={22} c="var(--faint)" />
          </div>
          <h2 style={{ fontSize: 17, marginBottom: 6 }}>
            {tab === "unread" ? "All caught up!" : "No notifications yet"}
          </h2>
          <p style={{ fontSize: 13.5, color: "var(--mut)", margin: 0 }}>
            {tab === "unread"
              ? "You have no unread notifications right now."
              : "When students reply to your posts, mention you, or post in your communities, they will appear here."}
          </p>
        </div>
      ) : (
        <div className="raised" style={{ overflow: "hidden", padding: 0 }}>
          {shown.map((n, i) => {
            const st = TYPE_STYLE[n.type] || TYPE_STYLE.system;
            return (
              <button
                key={n.id || i}
                type="button"
                onClick={() => openNotif(n)}
                className="cn-press"
                style={{
                  width: "100%",
                  textAlign: "left",
                  padding: "16px 18px",
                  display: "flex",
                  gap: 14,
                  alignItems: "flex-start",
                  border: "none",
                  borderBottom: i < shown.length - 1 ? "1px solid var(--brd)" : "none",
                  background: n.unread ? "rgba(59,130,246,.07)" : "transparent",
                  cursor: "pointer",
                  transition: "background .15s",
                }}
              >
                <div style={{ width: 42, height: 42, borderRadius: "50%", display: "flex", alignItems: "center", justifyContent: "center", background: st.bg, flexShrink: 0 }}>
                  <Ic n={st.icon} s={18} c={st.c} />
                </div>
                <div style={{ minWidth: 0, flex: 1 }}>
                  <p style={{ fontSize: 14, lineHeight: 1.5, margin: "0 0 4px", color: "var(--txt)", fontWeight: n.unread ? 600 : 400, overflowWrap: "anywhere" }}>
                    {n.text}
                  </p>
                  <span style={{ fontSize: 12, color: "var(--faint)" }}>{n.time}</span>
                </div>
                {n.unread && (
                  <span style={{ width: 9, height: 9, borderRadius: "50%", background: "var(--accent)", marginTop: 8, flexShrink: 0 }} />
                )}
              </button>
            );
          })}
        </div>
      )}
    </div>
    </PullToRefresh>
  );
}
