import { useEffect, useState, useCallback } from "react";
import { useNavigate, useParams } from "react-router-dom";
import useSeo from "../hooks/useSeo";
import { UNIVERSITIES } from "../university";
import Ic from "../components/Ic";
import { Modal, Skel, BackToTop } from "../components/ui/shared";
import PullToRefresh from "../components/ui/PullToRefresh";
import UserAvatar, { AvatarStack } from "../components/ui/UserAvatar";
import VerifiedBadge from "../components/ui/VerifiedBadge";
import RichTextView from "../components/ui/RichTextView";
import RichComposer, { markupToHtml, stripMarkup } from "../components/ui/RichComposer";
import AuthorPopover from "../components/feed/AuthorPopover";
import QuickAskModal from "../modals/QuickAskModal";
import {
  COMMUNITY_CATEGORIES, getCommunity, updateCommunity, followCommunity, unfollowCommunity, updateCommunityNotifs,
  listCommunityPosts, likeCommunityPost, repostCommunityPost, undoRepostCommunityPost,
  bookmarkCommunityPost, deleteCommunityPost, listCommunityPostComments, createCommunityPostComment,
  reportCommunityPost, listCommunityMembers, setCommunityRole, voteCommunityPoll,
} from "../api/communities";

function CommunityPostCard({ post, communityVisibility, user, onLogin, toast, onDeleted, onOpenProfile, onOpenMention }) {
  const [liked, setLiked] = useState(!!post.liked);
  const [likes, setLikes] = useState(post.likes || 0);
  const [reposted, setReposted] = useState(!!post.reposted);
  const [reposts, setReposts] = useState(post.reposts_count || 0);
  const [repostMenu, setRepostMenu] = useState(false);
  const [bookmarked, setBookmarked] = useState(!!post.bookmarked);
  const [moreMenu, setMoreMenu] = useState(false);
  const [commentsOpen, setCommentsOpen] = useState(false);
  const [comments, setComments] = useState([]);
  const [cLoading, setCLoading] = useState(false);
  const [cDraft, setCDraft] = useState("");
  const [cBusy, setCBusy] = useState(false);
  const [cCount, setCCount] = useState(post.comments_count || 0);
  const [pollState, setPollState] = useState({
    options: post.poll_options || [],
    total: post.poll_total_votes || 0,
    myOpt: post.my_poll_option ?? null,
  });

  const handleVotePoll = async (optId) => {
    if (!user) { onLogin("vote in polls"); return; }
    try {
      const res = await voteCommunityPoll(post.id, optId);
      setPollState({ options: res.poll_options || [], total: res.poll_total_votes || 0, myOpt: res.my_poll_option });
    } catch (e) { toast(e.message || "Could not record vote.", "error"); }
  };

  const toggleLike = async () => {
    if (!user) { onLogin("like community posts"); return; }
    const prevLiked = liked;
    const prevLikes = likes;
    setLiked(!prevLiked);
    setLikes(prevLiked ? Math.max(0, prevLikes - 1) : prevLikes + 1);
    try {
      const r = await likeCommunityPost(post.id);
      setLiked(r.liked); setLikes(r.likes);
    } catch {
      setLiked(prevLiked); setLikes(prevLikes);
      toast("Could not update like.", "error");
    }
  };

  const handleRepostAction = async (undo = false) => {
    setRepostMenu(false);
    if (!user) { onLogin("repost community posts"); return; }
    if (communityVisibility === "private") {
      toast("Posts in private communities cannot be reposted publicly.", "info");
      return;
    }
    const prevR = reposted;
    const prevN = reposts;
    const nextR = !undo;
    setReposted(nextR);
    setReposts(nextR ? prevN + (prevR ? 0 : 1) : Math.max(0, prevN - (prevR ? 1 : 0)));
    try {
      const r = undo ? await undoRepostCommunityPost(post.id) : await repostCommunityPost(post.id);
      setReposted(!!r.reposted);
      setReposts(r.reposts ?? prevN);
      toast(r.reposted ? "Reposted to campus feed!" : "Repost removed.", "success");
    } catch (e) {
      setReposted(prevR);
      setReposts(prevN);
      toast(e.message || "Could not update repost.", "error");
    }
  };

  const toggleBookmark = async () => {
    if (!user) { onLogin("bookmark community posts"); return; }
    const prev = bookmarked;
    setBookmarked(!prev);
    try {
      const r = await bookmarkCommunityPost(post.id);
      setBookmarked(!!r.bookmarked);
    } catch {
      setBookmarked(prev);
      toast("Could not update bookmark.", "error");
    }
  };

  const toggleComments = async () => {
    const next = !commentsOpen;
    setCommentsOpen(next);
    if (next && comments.length === 0) {
      setCLoading(true);
      listCommunityPostComments(post.id).then(setComments).catch(() => {}).finally(() => setCLoading(false));
    }
  };

  const postComment = async () => {
    if (!user) { onLogin("comment on community posts"); return; }
    const plain = stripMarkup(cDraft).trim();
    if (!plain) return;
    setCBusy(true);
    try {
      const created = await createCommunityPostComment(post.id, { body: plain, bodyHtml: markupToHtml(cDraft.trim()) });
      setComments((prev) => [created, ...prev]);
      setCCount((n) => n + 1);
      setCDraft("");
    } catch (e) { toast(e.message || "Could not post comment.", "error"); }
    finally { setCBusy(false); }
  };

  const handleReport = async () => {
    if (!user) { onLogin("report content"); return; }
    const reason = window.prompt("Why are you reporting this community post?");
    if (!reason || reason.trim().length < 5) return;
    try { await reportCommunityPost(post.id, reason.trim()); toast("Reported for moderation.", "success"); }
    catch (e) { toast(e.message || "Could not report.", "error"); }
  };

  const handleDelete = async () => {
    if (!window.confirm("Delete this community post?")) return;
    try { await deleteCommunityPost(post.id); onDeleted(post.id); toast("Post deleted.", "success"); }
    catch (e) { toast(e.message || "Could not delete.", "error"); }
  };

  return (
    <article className="fcard fu cpost-card">
      {post.reposted_by && (
        <div className="cpost-repost-banner">
          <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
            <polyline points="17 1 21 5 17 9" /><path d="M3 11V9a4 4 0 0 1 4-4h14" />
            <polyline points="7 23 3 19 7 15" /><path d="M21 13v2a4 4 0 0 1-4 4H3" />
          </svg>
          <span>{post.reposted_by.name || `@${post.reposted_by.username}`} reposted</span>
        </div>
      )}

      <header className="fcard-head">
        <button type="button" onClick={(e) => post.user?.id && onOpenProfile({ userId: post.user.id, anchor: e.currentTarget })}>
          <UserAvatar src={post.user?.avatar_url} av={post.user?.av} bg={post.user?.bg} size={42} />
        </button>
        <div className="fcard-who">
          <button type="button" className="fcard-name" onClick={(e) => post.user?.id && onOpenProfile({ userId: post.user.id, anchor: e.currentTarget })}>
            <span className="fcard-name-txt">{post.user?.name}</span>
            {post.user?.staff && <Ic n="shield" s={12} c="var(--accent)" />}
            {post.user?.is_verified_student && <VerifiedBadge size={14} />}
          </button>
          <div className="fcard-meta">
            {post.user?.username && <>@{post.user.username} · </>}{post.time}
          </div>
        </div>
        <div className="fcard-badges">
          {post.is_important && <span className="badge-promo">Announcement</span>}
        </div>
      </header>

      {post.title && <h3 style={{ fontSize: 17, fontFamily: "'DM Sans',sans-serif", fontWeight: 800, marginBottom: 6 }}>{post.title}</h3>}
      <RichTextView body={post.body} bodyHtml={post.body_html} onMention={onOpenMention} style={{ fontSize: 14.5, color: "var(--txt)", lineHeight: 1.65 }} />
      {post.image_url && (
        <div style={{ marginTop: 12, borderRadius: 14, overflow: "hidden", background: "var(--surfH)" }}>
          <img src={post.image_url} alt={post.title || "Community post media"} style={{ width: "100%", maxHeight: 440, objectFit: "contain" }} loading="lazy" />
        </div>
      )}

      {pollState.options.length > 0 && (
        <div style={{ display: "flex", flexDirection: "column", gap: 8, margin: "12px 0 4px" }}>
          {pollState.options.map((opt) => (
            <button
              key={opt.id}
              type="button"
              onClick={() => handleVotePoll(opt.id)}
              className="cn-press"
              style={{
                position: "relative",
                overflow: "hidden",
                textAlign: "left",
                padding: "10px 14px",
                borderRadius: 12,
                border: opt.voted ? "1.5px solid var(--accent)" : "1px solid var(--brd)",
                background: "var(--surfH)",
                color: "var(--txt)",
                cursor: "pointer",
                display: "flex",
                justifyContent: "space-between",
                alignItems: "center",
                fontWeight: opt.voted ? 700 : 500,
              }}
            >
              <span
                style={{
                  position: "absolute",
                  inset: 0,
                  width: `${opt.percent || 0}%`,
                  background: opt.voted ? "rgba(59,130,246,.22)" : "rgba(148,163,184,.14)",
                  transition: "width .3s ease",
                  pointerEvents: "none",
                }}
              />
              <span style={{ position: "relative", zIndex: 1 }}>{opt.text}</span>
              <span style={{ position: "relative", zIndex: 1, fontSize: 12, fontWeight: 700, color: opt.voted ? "var(--accent)" : "var(--mut)" }}>
                {opt.percent || 0}% ({opt.votes || 0})
              </span>
            </button>
          ))}
          <div style={{ fontSize: 12, color: "var(--mut)" }}>
            {pollState.total} {pollState.total === 1 ? "vote" : "votes"} · Tap an option to vote
          </div>
        </div>
      )}

      {/* §11 Action row: comment · repost · like · bookmark · more */}
      <footer className="cpost-actions-row">
        <button type="button" className="cpost-act cn-press" onClick={toggleComments} aria-label="Comments">
          <Ic n="msg" s={16} />
          <span>{cCount > 0 ? cCount : ""}</span>
        </button>

        <div className="cpost-act-wrap">
          <button
            type="button"
            className={`cpost-act cn-press${reposted ? " is-reposted" : ""}`}
            onClick={() => setRepostMenu((v) => !v)}
            disabled={communityVisibility === "private"}
            title={communityVisibility === "private" ? "Private community posts cannot be reposted" : "Repost"}
            aria-label="Repost"
            aria-expanded={repostMenu}
          >
            <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.1" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
              <polyline points="17 1 21 5 17 9" /><path d="M3 11V9a4 4 0 0 1 4-4h14" />
              <polyline points="7 23 3 19 7 15" /><path d="M21 13v2a4 4 0 0 1-4 4H3" />
            </svg>
            <span>{reposts > 0 ? reposts : ""}</span>
          </button>
          {repostMenu && (
            <div className="cpost-popover cn-modal-surface" role="menu">
              <button
                type="button"
                role="menuitem"
                className="cpost-pop-item"
                onClick={() => handleRepostAction(reposted)}
              >
                {reposted ? "Undo repost" : "Repost to feed"}
              </button>
            </div>
          )}
        </div>

        <button type="button" className={`cpost-act cn-press${liked ? " is-liked" : ""}`} onClick={toggleLike} aria-label="Like">
          <Ic n="heart" s={16} c={liked ? "#EF4444" : "currentColor"} />
          <span>{likes > 0 ? likes : ""}</span>
        </button>

        <button type="button" className={`cpost-act cn-press${bookmarked ? " is-saved" : ""}`} onClick={toggleBookmark} aria-label="Bookmark">
          <Ic n="bookmark" s={16} c={bookmarked ? "var(--accent)" : "currentColor"} />
        </button>

        <div className="cpost-act-wrap">
          <button type="button" className="cpost-act cn-press" onClick={() => setMoreMenu((v) => !v)} aria-label="More options" aria-expanded={moreMenu}>
            <svg width="17" height="17" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true">
              <circle cx="5" cy="12" r="2" /><circle cx="12" cy="12" r="2" /><circle cx="19" cy="12" r="2" />
            </svg>
          </button>
          {moreMenu && (
            <div className="cpost-popover cpost-popover--right cn-modal-surface" role="menu">
              <button type="button" role="menuitem" className="cpost-pop-item" onClick={() => { setMoreMenu(false); handleReport(); }}>
                Report post
              </button>
              {post.can_manage && (
                <button type="button" role="menuitem" className="cpost-pop-item is-danger" onClick={() => { setMoreMenu(false); handleDelete(); }}>
                  Delete post
                </button>
              )}
            </div>
          )}
        </div>
      </footer>

      {commentsOpen && (
        <div style={{ marginTop: 12, paddingTop: 12, borderTop: "1px solid var(--brd)" }}>
          {user && (
            <div style={{ marginBottom: 12 }}>
              <RichComposer value={cDraft} onChange={setCDraft} placeholder="Write a comment…" submitLabel="Comment" submitting={cBusy} onSubmit={postComment} minHeight={60} compact />
            </div>
          )}
          {cLoading ? <p style={{ fontSize: 13, color: "var(--mut)" }}>Loading comments…</p> : comments.length === 0 ? (
            <p style={{ fontSize: 13, color: "var(--mut)" }}>No comments yet.</p>
          ) : (
            <div style={{ display: "flex", flexDirection: "column", gap: 10 }}>
              {comments.map((cm) => (
                <div key={cm.id} style={{ display: "flex", gap: 10, padding: "10px 12px", borderRadius: 12, background: "var(--surfH)" }}>
                  <UserAvatar src={cm.user?.avatar_url} av={cm.user?.av} bg={cm.user?.bg} size={30} border="none" />
                  <div style={{ flex: 1, minWidth: 0 }}>
                    <div className="cmt-head" style={{ marginBottom: 3 }}>
                      <div style={{ fontSize: 13, fontWeight: 700, overflowWrap: "anywhere" }}>{cm.user?.name}</div>
                      <div className="cmt-sub">
                        {cm.user?.username && <span className="cmt-handle">@{cm.user.username}</span>}
                        {cm.user?.username && cm.time && <span aria-hidden="true">·</span>}
                        <span className="cmt-time">{cm.time}</span>
                      </div>
                    </div>
                    <RichTextView body={cm.body} bodyHtml={cm.body_html} onMention={onOpenMention} style={{ fontSize: 13.5, marginTop: 2 }} />
                  </div>
                </div>
              ))}
            </div>
          )}
        </div>
      )}
    </article>
  );
}

export default function CommunityDetailPage({ user, onLogin, toast }) {
  const { slug } = useParams();
  const navigate = useNavigate();
  const [comm, setComm] = useState(null);

  useSeo(
    comm
      ? {
          title: `${comm.name} — ${(UNIVERSITIES[comm.university] || UNIVERSITIES.atbu).shortName} Community | CampusNetwork (Cenet)`,
          description: (comm.description || `Join ${comm.name} on CampusNetwork (Cenet).`).slice(0, 158),
          canonical: `https://campusnetwork.com.ng/communities/${comm.slug}`,
          ogImage: comm.cover_url || comm.avatar_url || undefined,
        }
      : {}
  );
  const [posts, setPosts] = useState([]);
  const [tab, setTab] = useState("activity"); // activity | posts | likes
  const [sort, setSort] = useState("recent");
  const [loading, setLoading] = useState(true);
  const [headMenuOpen, setHeadMenuOpen] = useState(false);
  const [membersOpen, setMembersOpen] = useState(false);
  const [members, setMembers] = useState([]);
  const [profileTarget, setProfileTarget] = useState(null);
  const [editOpen, setEditOpen] = useState(false);
  const [editForm, setEditForm] = useState({ name: "", description: "", category: "Campus Life", rules: "", avatar: null, cover: null });
  const [editBusy, setEditBusy] = useState(false);

  // Admin floating composer modal
  const [composerOpen, setComposerOpen] = useState(false);

  const loadAll = useCallback(() => {
    setLoading(true);
    return Promise.all([getCommunity(slug), listCommunityPosts(slug, { sort, tab })])
      .then(([c, p]) => { setComm(c); setPosts(p.results); })
      .catch(() => { toast("Community not found.", "error"); navigate("/communities"); })
      .finally(() => setLoading(false));
  }, [slug, sort, tab, navigate, toast]);

  useEffect(() => { loadAll(); }, [loadAll]);

  const toggleFollow = async () => {
    if (!user) { onLogin("follow this community"); return; }
    try {
      const res = comm.is_following ? await unfollowCommunity(comm.slug) : await followCommunity(comm.slug);
      setComm((p) => ({ ...p, is_following: res.is_following, followers_count: res.followers_count, notif_level: res.notif_level || p.notif_level }));
      toast(res.is_following ? `Following ${comm.name}` : `Unfollowed ${comm.name}`, "success");
    } catch (e) { toast(e.message || "Could not update follow.", "error"); }
  };

  const changeNotif = async (lvl) => {
    try {
      const res = await updateCommunityNotifs(comm.slug, lvl);
      setComm((p) => ({ ...p, notif_level: res.notif_level }));
      toast("Notification preference saved.", "success");
    } catch (e) { toast(e.message || "Could not save preference.", "error"); }
  };

  const openMembers = async () => {
    setMembersOpen(true);
    listCommunityMembers(comm.slug).then(setMembers).catch(() => setMembers([]));
  };

  const changeRole = async (uid, role) => {
    try {
      await setCommunityRole(comm.slug, uid, role);
      setMembers((prev) => prev.map((m) => (m.user.id === uid ? { ...m, role } : m)));
      toast("Member role updated.", "success");
    } catch (e) { toast(e.message || "Could not update role.", "error"); }
  };

  if (loading || !comm) {
    return (
      <div className="comm-page">
        <div className="raised" style={{ padding: 28 }}><Skel h={160} mb={16} /><Skel h={24} w="45%" mb={8} /><Skel h={14} w="75%" /></div>
      </div>
    );
  }

  const shareCommunity = async () => {
    const shareUrl = `${window.location.origin}/communities/${comm.slug}`;
    try {
      if (navigator.share) {
        await navigator.share({ title: comm.name, text: comm.description, url: shareUrl });
      } else {
        await navigator.clipboard?.writeText(shareUrl);
        toast("Community link copied!", "success");
      }
    } catch { /* cancelled */ }
  };

  const tabIndex = tab === "activity" ? 0 : tab === "posts" ? 1 : 2;

  return (
    <PullToRefresh topOffset={60} onRefresh={loadAll}>
    <div className="comm-page">
      {/* §10 Channel Head Redesign ("Channel Head" reference) */}
      <section className="raised ch-head fu">
        {/* Cover banner with circular Back & Overflow menu */}
        <div
          className="ch-cover"
          style={{
            background: comm.cover_url
              ? undefined
              : `linear-gradient(135deg, ${comm.accent_color || "#2563EB"}, #0E1A33)`,
          }}
        >
          {comm.cover_url && <img src={comm.cover_url} alt={comm.name} />}
          <div className="ch-topbar">
            <button type="button" className="ch-circle-btn cn-press" onClick={() => navigate("/communities")} aria-label="Back to Communities">
              <Ic n="arrowL" s={18} />
            </button>
            <div style={{ position: "relative" }}>
              <button
                type="button"
                className="ch-circle-btn cn-press"
                onClick={() => setHeadMenuOpen((v) => !v)}
                aria-label="Community options"
                aria-expanded={headMenuOpen}
              >
                <svg width="18" height="18" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true">
                  <circle cx="5" cy="12" r="2" /><circle cx="12" cy="12" r="2" /><circle cx="19" cy="12" r="2" />
                </svg>
              </button>
              {headMenuOpen && (
                <div className="cpost-popover cpost-popover--right cn-modal-surface" style={{ top: 48 }} role="menu">
                  <button type="button" role="menuitem" className="cpost-pop-item" onClick={() => { setHeadMenuOpen(false); openMembers(); }}>
                    View members ({comm.followers_count})
                  </button>
                  <button type="button" role="menuitem" className="cpost-pop-item" onClick={() => { setHeadMenuOpen(false); shareCommunity(); }}>
                    Share community link
                  </button>
                  {(comm.my_role === "owner" || user?.role === "admin") && (
                    <button
                      type="button"
                      role="menuitem"
                      className="cpost-pop-item"
                      onClick={() => {
                        setHeadMenuOpen(false);
                        setEditForm({
                          name: comm.name || "",
                          description: comm.description || "",
                          category: comm.category || "Campus Life",
                          rules: comm.rules || "",
                          avatar: null,
                          cover: null,
                        });
                        setEditOpen(true);
                      }}
                    >
                      Edit community
                    </button>
                  )}
                </div>
              )}
            </div>
          </div>
        </div>

        <div className="ch-body">
          {/* Title block left + Community Avatar right */}
          <div className="ch-identity">
            <div className="ch-identity-txt">
              <h1 className="ch-name">
                <span>{comm.name}</span>
                {comm.is_official && <VerifiedBadge size={18} />}
              </h1>
              <div className="ch-handle">@{comm.slug}</div>
            </div>
            <div className="ch-avatar" style={{ background: comm.accent_color || "#2563EB" }}>
              {comm.avatar_url ? <img src={comm.avatar_url} alt={comm.name} /> : <span>{(comm.name || "C")[0].toUpperCase()}</span>}
            </div>
          </div>

          <p className="ch-bio">{comm.description}</p>

          {/* Overlapping member avatar stack + count */}
          <button type="button" className="ch-members-row cn-press" onClick={openMembers}>
            <AvatarStack items={comm.member_avatars || []} size="xs" max={4} />
            <span>
              <strong>{comm.followers_count}</strong> {comm.followers_count === 1 ? "member" : "members"} · {comm.posts_count} posts
            </span>
          </button>

          {/* Primary Join/Joined button + Share button */}
          <div className="ch-cta-row">
            {comm.my_role === "owner" ? (
              <button
                type="button"
                className="ch-join-btn is-joined cn-press"
                onClick={() => {
                  setEditForm({
                    name: comm.name || "",
                    description: comm.description || "",
                    category: comm.category || "Campus Life",
                    rules: comm.rules || "",
                    avatar: null,
                    cover: null,
                  });
                  setEditOpen(true);
                }}
              >
                Manage Community
              </button>
            ) : (
              <button
                type="button"
                className={`ch-join-btn cn-press${comm.is_following ? " is-joined" : ""}`}
                onClick={toggleFollow}
              >
                {comm.is_following ? "Joined" : "Join Community"}
              </button>
            )}
            <button type="button" className="ch-share-btn cn-press" onClick={shareCommunity} aria-label="Share community">
              <Ic n="send" s={17} />
            </button>
            {comm.is_following && (
              <select
                className="inp ch-notif-sel"
                value={comm.notif_level || "all"}
                onChange={(e) => changeNotif(e.target.value)}
                aria-label="Community notification preferences"
              >
                <option value="all">All alerts</option>
                <option value="important">Important</option>
                <option value="none">Muted</option>
              </select>
            )}
          </div>

          {/* Rounded info card (Category / Created by) */}
          <button type="button" className="ch-info-card cn-press" onClick={openMembers}>
            <div className="ch-info-av" style={{ background: comm.accent_color || "#2563EB" }}>
              {comm.avatar_url ? <img src={comm.avatar_url} alt="" /> : <span>{(comm.name || "C")[0].toUpperCase()}</span>}
            </div>
            <div className="ch-info-txt">
              <strong>{comm.category}</strong>
              <span>
                {comm.creator_info?.name ? `Created by ${comm.creator_info.name}` : "Campus Community"}
                {comm.visibility === "private" ? " · Private" : " · Public"}
              </span>
            </div>
            <Ic n="arrow" s={16} c="var(--faint)" />
          </button>

          {/* Sliding indicator Tab Bar: Activity · Posts · Likes */}
          <div className="ch-tabs" role="tablist" aria-label="Community views">
            {[
              { id: "activity", label: "Activity" },
              { id: "posts", label: "Posts" },
              { id: "likes", label: "Likes" },
            ].map((tb) => (
              <button
                key={tb.id}
                type="button"
                role="tab"
                aria-selected={tab === tb.id}
                className={`ch-tab${tab === tb.id ? " on" : ""}`}
                onClick={() => setTab(tb.id)}
              >
                {tb.label}
              </button>
            ))}
            <span
              className="ch-tab-indicator"
              style={{ transform: `translate3d(${tabIndex * 100}%, 0, 0)` }}
              aria-hidden="true"
            />
          </div>
        </div>
      </section>

      <div className="pf-grid">
        <div style={{ minWidth: 0 }}>
          {/* Channel-style info banner for followers (admins post via the floating + button) */}
          {!comm.can_publish && (
            <div className="raised" style={{ padding: "12px 16px", marginBottom: 16, fontSize: 13, color: "var(--mut)", display: "flex", alignItems: "center", gap: 8 }}>
              <Ic n="info" s={15} c="var(--accent)" />
              <span>Channel mode: Community administrators publish official posts here. Followers can like, comment, vote on polls, and join the discussion below each post.</span>
            </div>
          )}

          {/* Posts sort bar */}
          <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center", marginBottom: 12 }}>
            <h2 style={{ fontSize: 18 }}>Community Updates</h2>
            <select className="cmt-sort-select" value={sort} onChange={(e) => setSort(e.target.value)} aria-label="Sort community posts">
              <option value="recent">Most Recent</option>
              <option value="popular">Most Liked</option>
              <option value="important">Announcements Only</option>
            </select>
          </div>

          {posts.length === 0 ? (
            <div className="raised lib-empty">
              <Ic n="msg" s={34} c="var(--faint)" />
              <h3>No posts yet</h3>
              <p>{comm.can_publish ? "Tap the + button to publish a post or poll!" : "Check back soon for updates from the community admins."}</p>
            </div>
          ) : (
            posts.map((p) => (
              <CommunityPostCard
                key={p.activity_key || p.id}
                post={p}
                communityVisibility={comm.visibility}
                user={user}
                onLogin={onLogin}
                toast={toast}
                onDeleted={(pid) => setPosts((prev) => prev.filter((x) => x.id !== pid))}
                onOpenProfile={setProfileTarget}
                onOpenMention={(handle, anchor) => setProfileTarget({ username: handle, anchor })}
              />
            ))
          )}
        </div>

        {/* Sidebar: Community Rules & Info */}
        <aside className="pf-side">
          <section className="raised pf-card">
            <h2>About &amp; Guidelines</h2>
            <p className="pf-card-sub">{comm.category} · {comm.visibility === "private" ? "Private" : "Public"} Community</p>
            {comm.rules ? (
              <p style={{ fontSize: 13.5, color: "var(--mut)", whiteSpace: "pre-line", lineHeight: 1.65 }}>{comm.rules}</p>
            ) : (
              <p style={{ fontSize: 13.5, color: "var(--mut)" }}>Follow CampusNetwork community standards: be respectful, stay on-topic, and support fellow students.</p>
            )}
          </section>
        </aside>
      </div>

      {/* Followers & Role Management Modal */}
      {membersOpen && (
        <Modal onClose={() => setMembersOpen(false)} maxW={480} showClose label="Community Followers">
          <div style={{ padding: "24px 20px" }}>
            <h3 style={{ fontSize: 19, marginBottom: 14 }}>Followers ({comm.followers_count})</h3>
            <div style={{ display: "flex", flexDirection: "column", gap: 10, maxHeight: 380, overflowY: "auto" }}>
              {members.map((m) => (
                <div key={m.id} style={{ display: "flex", alignItems: "center", justifyContent: "space-between", gap: 10, padding: "10px 12px", borderRadius: 12, background: "var(--surfH)" }}>
                  <div style={{ display: "flex", alignItems: "center", gap: 10, minWidth: 0 }}>
                    <UserAvatar src={m.user.avatar_url} av={m.user.av} bg={m.user.bg} size={36} border="none" />
                    <div style={{ minWidth: 0 }}>
                      <div style={{ fontWeight: 700, fontSize: 13.5 }}>{m.user.name}</div>
                      <div style={{ fontSize: 11.5, color: "var(--mut)" }}>@{m.user.username} · {m.role}</div>
                    </div>
                  </div>
                  {comm.my_role === "owner" && m.role !== "owner" && (
                    <select
                      className="cmt-sort-select"
                      value={m.role}
                      onChange={(e) => changeRole(m.user.id, e.target.value)}
                      aria-label={`Role for ${m.user.name}`}
                    >
                      <option value="follower">Follower</option>
                      <option value="moderator">Moderator</option>
                      <option value="admin">Admin</option>
                    </select>
                  )}
                </div>
              ))}
            </div>
          </div>
        </Modal>
      )}

      {editOpen && (
        <Modal onClose={() => !editBusy && setEditOpen(false)} maxW={520} showClose label="Edit Community">
          <form
            onSubmit={async (e) => {
              e.preventDefault();
              setEditBusy(true);
              try {
                const fd = new FormData();
                fd.append("name", editForm.name.trim());
                fd.append("description", editForm.description.trim());
                fd.append("category", editForm.category);
                fd.append("rules", editForm.rules);
                if (editForm.avatar) fd.append("avatar", editForm.avatar);
                if (editForm.cover) fd.append("cover_image", editForm.cover);
                const updated = await updateCommunity(comm.slug, fd);
                setComm((p) => ({ ...p, ...updated }));
                setEditOpen(false);
                toast("Community updated!", "success");
              } catch (err) {
                toast(err.message || "Could not update community.", "error");
              } finally { setEditBusy(false); }
            }}
            style={{ padding: "24px 22px 20px", display: "flex", flexDirection: "column", gap: 12 }}
          >
            <h3 style={{ fontSize: 20 }}>Edit Community</h3>
            <div>
              <label className="lf-label">Community Name</label>
              <input className="inp" required value={editForm.name} onChange={(e) => setEditForm((p) => ({ ...p, name: e.target.value }))} />
            </div>
            <div>
              <label className="lf-label">Category</label>
              <select className="inp" value={editForm.category} onChange={(e) => setEditForm((p) => ({ ...p, category: e.target.value }))}>
                {COMMUNITY_CATEGORIES.filter((c) => c !== "All").map((c) => <option key={c} value={c}>{c}</option>)}
              </select>
            </div>
            <div>
              <label className="lf-label">Description</label>
              <textarea className="inp" style={{ minHeight: 74 }} required value={editForm.description} onChange={(e) => setEditForm((p) => ({ ...p, description: e.target.value }))} />
            </div>
            <div>
              <label className="lf-label">Community Rules / Guidelines</label>
              <textarea className="inp" style={{ minHeight: 64 }} value={editForm.rules} onChange={(e) => setEditForm((p) => ({ ...p, rules: e.target.value }))} />
            </div>
            <div className="sug-2">
              <div>
                <label className="lf-label">Profile Photo (Avatar)</label>
                <input type="file" accept="image/*" className="inp" style={{ paddingTop: 9 }} onChange={(e) => setEditForm((p) => ({ ...p, avatar: e.target.files?.[0] || null }))} />
              </div>
              <div>
                <label className="lf-label">Cover Photo</label>
                <input type="file" accept="image/*" className="inp" style={{ paddingTop: 9 }} onChange={(e) => setEditForm((p) => ({ ...p, cover: e.target.files?.[0] || null }))} />
              </div>
            </div>
            <div style={{ display: "flex", gap: 10, justifyContent: "flex-end", marginTop: 4 }}>
              <button type="button" className="btn btn-out" onClick={() => setEditOpen(false)} disabled={editBusy}>Cancel</button>
              <button type="submit" className="btn btn-pri" disabled={editBusy}>{editBusy ? "Saving…" : "Save Changes"}</button>
            </div>
          </form>
        </Modal>
      )}

      {profileTarget && (
        <AuthorPopover
          userId={profileTarget.userId}
          username={profileTarget.username}
          anchor={profileTarget.anchor}
          viewer={user}
          toast={toast}
          onGuest={(a) => { setProfileTarget(null); onLogin(a); }}
          onClose={() => setProfileTarget(null)}
        />
      )}

      <BackToTop
        onAsk={comm.can_publish ? () => setComposerOpen(true) : null}
        askLabel="Post"
        topLabel="Back to top"
      />

      {composerOpen && comm.can_publish && (
        <QuickAskModal
          community={comm}
          user={user}
          onLogin={onLogin}
          toast={toast}
          onClose={() => setComposerOpen(false)}
          onPosted={(created) => {
            setPosts((prev) => [created, ...prev]);
            setComm((p) => (p ? { ...p, posts_count: (p.posts_count || 0) + 1 } : p));
          }}
        />
      )}
    </div>
    </PullToRefresh>
  );
}
