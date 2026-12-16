import { useState, useEffect, useRef } from 'react';
import { Link, useNavigate, useSearchParams } from 'react-router-dom';
import T from '../tokens';
import Ic from '../components/Ic';
import { Modal, Skel, Stars } from '../components/ui/shared';
import UserAvatar from '../components/ui/UserAvatar';
import CategoryPicker from '../components/CategoryPicker';
import { SugLanding, useSectionLanding } from '../components/landings/SectionLandings';
import { listStaff } from '../api/staff';
import { getSUGRatings, rateSUG } from '../api/users';
import { startConversation } from '../api/chat';
import { listDepartments } from '../api/departments';

/**
 * Meet the SUG — Vertical Swipeable Card Deck Carousel (inspired by SUG_CARD.mp4)
 * - Smooth vertical swiping (touch swipe, pointer drag, wheel, keyboard Up/Down, nav arrows)
 * - Partial visibility of previous & next adjacent cards peeking above/below with next-card preview
 * - Displays uploaded profile pictures consistently
 * - Distinct SUG Performance Profile modal with real 1–5 star rating system (school & Cenet performance)
 * - "Send a Message" opens real SUG Chat conversation
 */
function StaffPage({ user, onLogin, toast }) {
  const navigate = useNavigate();
  const [searchParams] = useSearchParams();
  const [deptF, setDeptF] = useState("All");
  const [selected, setSelected] = useState(null);
  const [loading, setLoading] = useState(true);
  const [staff, setStaff] = useState([]);
  const [depts, setDepts] = useState([]);
  const [search, setSearch] = useState("");
  const [activeIdx, setActiveIdx] = useState(0);
  const [history, setHistory] = useState([]);
  const [dragX, setDragX] = useState(0);
  const [dragging, setDragging] = useState(false);
  const [flyDir, setFlyDir] = useState(0); // -1 left, 1 right, 0 idle
  const { showLanding, dismiss: dismissLanding, revisit: revisitLanding } = useSectionLanding("sug", user?.id);

  // SUG Profile & Rating state
  const [ratingData, setRatingData] = useState(null);
  const [myScore, setMyScore] = useState(0);
  const [hoverScore, setHoverScore] = useState(0);
  const [ratingComment, setRatingComment] = useState("");
  const [ratingBusy, setRatingBusy] = useState(false);
  const [chatBusy, setChatBusy] = useState(false);

  const startX = useRef(0);
  const startTime = useRef(0);
  const movedRef = useRef(false);

  useEffect(() => {
    if (showLanding) {
    return <SugLanding onContinue={dismissLanding} />;
  }

  if (!user) { setStaff([]); setLoading(false); return; }
    setLoading(true);
    listDepartments().then(setDepts).catch(() => {});
    listStaff()
      .then((s) => {
        setStaff(s);
        setLoading(false);
        const selId = searchParams.get("selected");
        if (selId) {
          const idx = s.findIndex((x) => String(x.id) === String(selId));
          if (idx >= 0) {
            setActiveIdx(idx);
            setSelected(s[idx]);
          }
        }
      })
      .catch(() => {
        toast("Could not load the SUG directory.", "error");
        setLoading(false);
      });
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [user?.id]);

  const filtered = staff.filter((s) => {
    const dOk = deptF === "All" || s.dept === deptF;
    const q = search.toLowerCase();
    const sOk =
      s.name.toLowerCase().includes(q) ||
      (s.role || "").toLowerCase().includes(q) ||
      (s.username || "").toLowerCase().includes(q);
    return dOk && sOk;
  });

  useEffect(() => {
    if (activeIdx >= filtered.length && filtered.length > 0) {
      setActiveIdx(0);
    }
  }, [filtered.length, activeIdx]);

  // Load detailed SUG performance ratings when opening an SUG profile
  useEffect(() => {
    if (!selected) { setRatingData(null); setMyScore(0); setRatingComment(""); return; }
    let live = true;
    getSUGRatings(selected.id)
      .then((d) => {
        if (!live) return;
        setRatingData(d);
        setMyScore(d.my_rating?.score || 0);
        setRatingComment(d.my_rating?.comment || "");
      })
      .catch(() => {});
    return () => { live = false; };
  }, [selected?.id]); // eslint-disable-line react-hooks/exhaustive-deps

  const stepTo = (next, recordHistory = false) => {
    if (!filtered.length) return;
    const clamped = Math.max(0, Math.min(filtered.length - 1, next));
    if (clamped === activeIdx) return;
    if (recordHistory) setHistory((h) => [...h.slice(-24), activeIdx]);
    setActiveIdx(clamped);
  };

  const swipeNext = (dir = -1) => {
    if (!filtered.length) return;
    const nextIdx = activeIdx < filtered.length - 1 ? activeIdx + 1 : 0;
    setFlyDir(dir);
    setTimeout(() => {
      setHistory((h) => [...h.slice(-24), activeIdx]);
      setActiveIdx(nextIdx);
      setFlyDir(0);
      setDragX(0);
    }, 210);
  };

  const undoSwipe = () => {
    if (history.length > 0) {
      const prev = history[history.length - 1];
      setHistory((h) => h.slice(0, -1));
      setActiveIdx(Math.min(prev, Math.max(0, filtered.length - 1)));
      return;
    }
    if (activeIdx > 0) setActiveIdx((i) => i - 1);
  };

  // §7 Stacked-deck horizontal pointer/touch drag with velocity & spring-back
  const onPointerDown = (e) => {
    if (e.target.closest("button") || flyDir !== 0) return;
    startX.current = e.clientX ?? e.touches?.[0]?.clientX ?? 0;
    startTime.current = Date.now();
    movedRef.current = false;
    setDragging(true);
    setDragX(0);
    e.currentTarget.setPointerCapture?.(e.pointerId);
  };
  const onPointerMove = (e) => {
    if (!dragging) return;
    const x = e.clientX ?? e.touches?.[0]?.clientX ?? startX.current;
    const dx = Math.max(-240, Math.min(240, x - startX.current));
    if (Math.abs(dx) > 8) movedRef.current = true;
    setDragX(dx);
  };
  const onPointerUp = () => {
    if (!dragging) return;
    setDragging(false);
    const dt = Math.max(1, Date.now() - startTime.current);
    const velocity = Math.abs(dragX) / dt; // px/ms
    if (Math.abs(dragX) > 78 || (Math.abs(dragX) > 36 && velocity > 0.45)) {
      if (dragX > 0 && history.length > 0 && activeIdx > 0) {
        // Reverse right swipe can bring back previous if user drags right from deep in stack?
        // Per §7: drag left or right promotes next; Undo/reverse restores history.
        swipeNext(1);
      } else {
        swipeNext(dragX < 0 ? -1 : 1);
      }
    } else {
      setDragX(0);
    }
  };

  const submitRating = async () => {
    if (showLanding) {
    return <SugLanding onContinue={dismissLanding} />;
  }

  if (!user) { onLogin("rate SUG representatives"); return; }
    if (!selected) return;
    if (myScore < 1 || myScore > 5) { toast("Select a 1 to 5 star performance rating", "error"); return; }
    setRatingBusy(true);
    try {
      const res = await rateSUG(selected.id, myScore, ratingComment.trim());
      toast("Performance rating saved!", "success");
      setStaff((prev) =>
        prev.map((x) => (x.id === selected.id ? { ...x, sugRating: res.sug_rating, sugRatingsCount: res.sug_ratings_count, mySugRating: myScore } : x)),
      );
      setSelected((prev) => (prev ? { ...prev, sugRating: res.sug_rating, sugRatingsCount: res.sug_ratings_count, mySugRating: myScore } : prev));
      const fresh = await getSUGRatings(selected.id);
      setRatingData(fresh);
    } catch (e) {
      toast(e.message || "Could not submit your rating.", "error");
    } finally { setRatingBusy(false); }
  };

  const openSugChat = async (rep) => {
    if (showLanding) {
    return <SugLanding onContinue={dismissLanding} />;
  }

  if (!user) { onLogin("message an SUG representative"); return; }
    setChatBusy(true);
    try {
      const convo = await startConversation(rep.id);
      setSelected(null);
      navigate(`/chats?c=${convo.id}`);
    } catch (e) {
      toast(e.message || "Could not start SUG chat.", "error");
    } finally { setChatBusy(false); }
  };

  const renderCardSlot = (s, stackDepth) => {
    // stackDepth: 0 = top active card, 1 = peeking right-tilted card, 2 = peeking left-tilted card
    const isTop = stackDepth === 0;
    const tx = isTop
      ? (flyDir !== 0 ? flyDir * 420 : dragX)
      : stackDepth === 1
        ? 26
        : -26;
    const ty = isTop ? Math.abs(dragX) * 0.05 : stackDepth * 10;
    const rot = isTop
      ? (flyDir !== 0 ? flyDir * 18 : dragX * 0.055)
      : stackDepth === 1
        ? 7.5
        : -7.5;
    const scale = isTop ? 1 : stackDepth === 1 ? 0.93 : 0.88;
    const opacity = isTop ? (flyDir !== 0 ? 0 : 1) : stackDepth === 1 ? 0.88 : 0.72;
    const zIndex = 10 - stackDepth;
    const avgScore = s.sugRatingsCount > 0 ? s.sugRating : s.rating;

    return (
      <article
        key={s.id}
        className={`sug-deck-card sug-fan-card${isTop ? " active" : ""}`}
        aria-hidden={!isTop}
        style={{
          transform: `translate3d(${tx}px, ${ty}px, 0) rotate(${rot}deg) scale(${scale})`,
          opacity,
          zIndex,
          pointerEvents: isTop ? "auto" : "none",
          transition: dragging && isTop
            ? "none"
            : "transform 280ms var(--m-ease-out, cubic-bezier(0.22,1,0.36,1)), opacity 220ms ease",
        }}
        onClick={() => {
          if (!isTop || movedRef.current) return;
          setSelected(s);
        }}
      >
        <div className="sug-deck-banner">
          <span className="sug-deck-badge"><Ic n="shield" s={12} c="#93C5FD" /> Verified SUG</span>
          <span className="sug-deck-dept">{s.dept}</span>
        </div>

        <div className="sug-deck-body">
          <div style={{ display: "flex", alignItems: "center", gap: 16, marginBottom: 14 }}>
            <UserAvatar src={s.avatarUrl} av={s.av} bg={s.bg} size={74} online={s.online} border="4px solid var(--surf)" />
            <div style={{ minWidth: 0, textAlign: "left", flex: 1 }}>
              <h3 style={{ fontSize: 19, fontFamily: "'DM Sans',sans-serif", fontWeight: 800, marginBottom: 2 }}>{s.name}</h3>
              {s.username && <div style={{ fontSize: 12.5, color: "var(--accent)", fontWeight: 700, marginBottom: 2 }}>@{s.username}</div>}
              <div style={{ fontSize: 13, color: "var(--mut)" }}>{s.role || "SUG Representative"}</div>
            </div>
          </div>

          {s.bio && (
            <p style={{ fontSize: 13.5, color: "var(--mut)", lineHeight: 1.55, marginBottom: 14, display: "-webkit-box", WebkitLineClamp: 2, WebkitBoxOrient: "vertical", overflow: "hidden", textAlign: "left" }}>
              {s.bio}
            </p>
          )}

          <div className="sug-deck-stats">
            <div>
              <div style={{ display: "flex", alignItems: "center", justifyContent: "center", gap: 4 }}>
                <Stars r={avgScore} />
              </div>
              <span>{s.sugRatingsCount > 0 ? `${s.sugRating}/5 (${s.sugRatingsCount} ratings)` : "Not rated yet"}</span>
            </div>
            <div>
              <strong>{s.answers}</strong>
              <span>Answers on Cenet</span>
            </div>
          </div>

          <div style={{ display: "flex", gap: 10, marginTop: 14 }}>
            <button type="button" className="btn btn-navy" style={{ flex: 1, height: 42 }} onClick={(e) => { e.stopPropagation(); setSelected(s); }}>
              View Profile &amp; Rate
            </button>
            <button type="button" className="btn btn-out" style={{ height: 42, padding: "0 16px" }} onClick={(e) => { e.stopPropagation(); openSugChat(s); }}>
              <Ic n="chat" s={15} /> Message
            </button>
          </div>
        </div>
      </article>
    );
  };

  if (showLanding) {
    return <SugLanding onContinue={dismissLanding} />;
  }

  if (!user) {
    return (
      <div style={{ flex: 1, minWidth: 0, maxWidth: 680, margin: "0 auto", padding: "28px 16px 40px" }}>
        <div className="raised lib-empty fu">
          <Ic n="lock" s={42} c="var(--accent)" />
          <h2>Sign in to Meet the SUG</h2>
          <p>
            The verified SUG directory, performance ratings, and direct SUG messaging are available to registered
            CampusNetwork (Cenet) students.
          </p>
          <div style={{ display: "flex", gap: 10, flexWrap: "wrap", justifyContent: "center", marginTop: 6 }}>
            <button type="button" className="btn btn-navy" onClick={() => onLogin("view the SUG directory")}>
              Sign In
            </button>
            <Link to="/apply" className="btn btn-out">
              Apply for SUG Access
            </Link>
          </div>
        </div>
      </div>
    );
  }

  return (
    <div style={{ flex: 1, minWidth: 0, maxWidth: 960, margin: "0 auto", padding: "12px 16px 32px" }} className="staff-wrap">
      <div className="fu" style={{ margin: "6px 0 18px", display: "flex", alignItems: "flex-start", justifyContent: "space-between", gap: 12 }}>
        <div>
          <h2 style={{ fontSize: 28, marginBottom: 4 }}>Meet the SUG</h2>
          <p style={{ fontSize: 14, color: "var(--mut)" }}>
            Verified SUG representatives on CampusNetwork (Cenet). Drag cards left or right, tap any card for details &amp; ratings, or message officials directly.{" "}
            <Link to="/apply" style={{ color: "var(--accent)", fontWeight: 700 }}>Apply for SUG Access</Link>.
          </p>
        </div>
        <button
          type="button"
          className="land-info-btn cn-press"
          aria-label="About SUG tour"
          title="Replay SUG intro"
          onClick={revisitLanding}
        >
          <Ic n="info" s={17} />
        </button>
      </div>

      <div style={{ marginBottom: 16, display: "flex", gap: 12, alignItems: "center", flexWrap: "wrap", position: "relative", zIndex: 200 }}>
        <div style={{ position: "relative", flex: 1, minWidth: 200 }}>
          <input className="inp" placeholder="Search SUG by name, @username, or office…" value={search} onChange={(e) => { setSearch(e.target.value); setActiveIdx(0); }} style={{ paddingLeft: 38 }} />
          <span style={{ position: "absolute", left: 12, top: "50%", transform: "translateY(-50%)", color: "var(--faint)" }}><Ic n="search" s={15} /></span>
        </div>
        <div style={{ position: "relative", zIndex: 300 }}>
          <CategoryPicker
            items={[
              { value: "All", label: "All Departments", dot: T.gold },
              ...depts.map((d) => ({ value: d.name, label: d.name, dot: d.color || T.gold })),
            ]}
            value={deptF}
            onChange={(v) => { setDeptF(v || "All"); setActiveIdx(0); }}
            placeholder="All Departments"
          />
        </div>
      </div>

      {loading ? (
        <div className="raised" style={{ padding: 28, maxWidth: 480, margin: "24px auto", textAlign: "center" }}>
          <div className="skel" style={{ width: 74, height: 74, borderRadius: "50%", margin: "0 auto 14px" }} />
          <Skel h={16} w="60%" mb={8} /><Skel h={12} w="45%" mb={0} />
        </div>
      ) : filtered.length === 0 ? (
        <div className="raised" style={{ padding: 44, textAlign: "center", color: "var(--mut)" }}>
          <Ic n="users" s={38} c="var(--faint)" />
          <h3 style={{ margin: "10px 0 6px" }}>No SUG representatives found</h3>
          <p style={{ fontSize: 14 }}>Try clearing your search or department filter.</p>
        </div>
      ) : (
        <div className="sug-fan-layout">
          <div className="sr-only" aria-live="polite" aria-atomic="true">
            {filtered[activeIdx] ? `${activeIdx + 1} of ${filtered.length}: ${filtered[activeIdx].name}, ${filtered[activeIdx].role || "SUG Representative"}` : ""}
          </div>

          {/* §7 Fanned Overlapping Stacked Card Deck ("SUG Cards" reference) */}
          <div
            className="sug-fan-stage"
            tabIndex={0}
            aria-label={`SUG representatives card deck, ${activeIdx + 1} of ${filtered.length}`}
            onKeyDown={(e) => {
              if (e.key === "ArrowRight") { e.preventDefault(); swipeNext(-1); }
              if (e.key === "ArrowLeft") { e.preventDefault(); undoSwipe(); }
            }}
            onPointerDown={onPointerDown}
            onPointerMove={onPointerMove}
            onPointerUp={onPointerUp}
            onPointerCancel={onPointerUp}
          >
            {/* Floating status badges around the stack */}
            <span className="sug-float-badge sug-float-badge--tl" aria-hidden="true">✨</span>
            <span className="sug-float-badge sug-float-badge--tr" aria-hidden="true">🏛️</span>
            <span className="sug-float-badge sug-float-badge--bl" aria-hidden="true">🔥</span>
            <span className="sug-float-badge sug-float-badge--br" aria-hidden="true">👍</span>

            {[2, 1, 0].map((depth) => {
              const idx = (activeIdx + depth) % filtered.length;
              if (depth > 0 && filtered.length <= depth) return null;
              return renderCardSlot(filtered[idx], depth);
            })}
          </div>

          {/* Stack position, dots, Undo & Prev/Next controls */}
          <div className="sug-fan-controls">
            <button
              type="button"
              className="sug-fan-ctrl cn-press"
              onClick={undoSwipe}
              disabled={history.length === 0 && activeIdx === 0}
              aria-label="Undo or previous representative"
              title="Undo / Previous"
            >
              <Ic n="arrowL" s={17} />
              <span>{history.length > 0 ? "Undo" : "Prev"}</span>
            </button>

            <div className="sug-fan-meta">
              <div className="sug-deck-dots" role="tablist" aria-label="SUG representatives">
                {filtered.slice(0, 10).map((s, i) => (
                  <button
                    key={s.id}
                    type="button"
                    role="tab"
                    aria-selected={i === activeIdx}
                    aria-label={`${i + 1} of ${filtered.length}: ${s.name}`}
                    className={i === activeIdx ? "on" : ""}
                    onClick={() => stepTo(i, true)}
                  />
                ))}
              </div>
              <span className="sug-fan-count">{activeIdx + 1} of {filtered.length}</span>
            </div>

            <button
              type="button"
              className="sug-fan-ctrl sug-fan-ctrl--pri cn-press"
              onClick={() => swipeNext(-1)}
              disabled={filtered.length <= 1}
              aria-label="Next representative"
            >
              <span>Next</span>
              <Ic n="arrow" s={17} c="#fff" />
            </button>
          </div>
        </div>
      )}

      {/* Distinct SUG Representative Performance Profile Modal */}
      {selected && (
        <Modal onClose={() => setSelected(null)} maxW={560} showClose label={`${selected.name} SUG Profile`}>
          <div style={{ background: `linear-gradient(135deg,${T.navy},${T.navyL})`, padding: "28px 24px 22px", color: "#fff" }}>
            <div style={{ display: "flex", gap: 16, alignItems: "center" }}>
              <UserAvatar src={selected.avatarUrl} av={selected.av} bg={selected.bg} size={76} online={selected.online} border="3px solid rgba(255,255,255,.35)" />
              <div style={{ minWidth: 0 }}>
                <span style={{ display: "inline-flex", alignItems: "center", gap: 5, fontSize: 11, fontWeight: 800, textTransform: "uppercase", letterSpacing: .5, padding: "3px 10px", borderRadius: 99, background: "rgba(96,165,250,.22)", color: "#BFDBFE", marginBottom: 6 }}>
                  <Ic n="shield" s={11} c="#93C5FD" /> Verified SUG Official
                </span>
                <h2 style={{ fontSize: 22, color: "#fff", marginBottom: 2 }}>{selected.name}</h2>
                <div style={{ fontSize: 13.5, color: "rgba(255,255,255,.8)" }}>
                  {selected.role} · {selected.dept}{selected.username ? ` · @${selected.username}` : ""}
                </div>
              </div>
            </div>
          </div>

          <div style={{ padding: 22 }}>
            {/* Performance Rating Overview Card */}
            <div className="sug-rating-box">
              <div className="sug-rating-big">
                <strong>{ratingData?.sug_ratings_count ? ratingData.sug_rating.toFixed(1) : "—"}</strong>
                <Stars r={ratingData?.sug_rating || 0} />
                <span>{ratingData?.sug_ratings_count || 0} student performance rating{(ratingData?.sug_ratings_count || 0) === 1 ? "" : "s"}</span>
              </div>
              <div className="sug-rating-bars">
                {[5, 4, 3, 2, 1].map((st) => {
                  const cnt = ratingData?.breakdown?.[String(st)] || 0;
                  const total = ratingData?.sug_ratings_count || 1;
                  const pct = ratingData?.sug_ratings_count ? Math.round((cnt / total) * 100) : 0;
                  return (
                    <div key={st} className="sug-rbar-row">
                      <span>{st}★</span>
                      <div className="sug-rbar-track"><div style={{ width: `${pct}%` }} /></div>
                      <small>{cnt}</small>
                    </div>
                  );
                })}
              </div>
            </div>

            {selected.bio && (
              <div style={{ padding: 14, background: "var(--surfH)", borderRadius: 14, marginBottom: 16, fontSize: 13.5, lineHeight: 1.65, color: "var(--mut)" }}>
                {selected.bio}
              </div>
            )}

            {/* Interactive Student Performance Rating Form */}
            {(!user || user.id !== selected.id) && (
              <div className="sug-rate-form">
                <h4 style={{ fontSize: 14.5, fontFamily: "'DM Sans',sans-serif", fontWeight: 800, marginBottom: 4 }}>
                  Rate {selected.name.split(" ")[0]}&apos;s Performance (School &amp; CampusNetwork)
                </h4>
                <p style={{ fontSize: 12.5, color: "var(--mut)", marginBottom: 10 }}>
                  Rate based on responsiveness, leadership on campus, and engagement on CampusNetwork.
                </p>
                <div style={{ display: "flex", gap: 6, marginBottom: 10 }}>
                  {[1, 2, 3, 4, 5].map((n) => (
                    <button
                      key={n}
                      type="button"
                      onMouseEnter={() => setHoverScore(n)}
                      onMouseLeave={() => setHoverScore(0)}
                      onClick={() => setMyScore(n)}
                      aria-label={`Rate ${n} out of 5 stars`}
                      style={{ fontSize: 28, lineHeight: 1, color: (hoverScore || myScore) >= n ? "#F59E0B" : "var(--brdS)", transition: "transform .12s" }}
                    >
                      ★
                    </button>
                  ))}
                  {myScore > 0 && <span style={{ alignSelf: "center", fontSize: 13, fontWeight: 700, color: "var(--accent)", marginLeft: 6 }}>{myScore}/5</span>}
                </div>
                <textarea
                  className="inp"
                  style={{ minHeight: 68, marginBottom: 10 }}
                  placeholder="Optional feedback on their campus & Cenet performance…"
                  value={ratingComment}
                  onChange={(e) => setRatingComment(e.target.value)}
                  maxLength={500}
                />
                <button type="button" className="btn btn-pri" style={{ height: 40 }} onClick={submitRating} disabled={ratingBusy}>
                  {ratingBusy ? "Saving…" : ratingData?.my_rating ? "Update My Rating" : "Submit Rating"}
                </button>
              </div>
            )}

            {/* Recent Performance Reviews */}
            {ratingData?.reviews?.length > 0 && (
              <div style={{ marginTop: 16, marginBottom: 16 }}>
                <h4 style={{ fontSize: 13, textTransform: "uppercase", letterSpacing: .5, color: "var(--faint)", marginBottom: 8 }}>Recent Ratings</h4>
                <div style={{ display: "flex", flexDirection: "column", gap: 8, maxHeight: 170, overflowY: "auto" }}>
                  {ratingData.reviews.slice(0, 6).map((rev) => (
                    <div key={rev.id} style={{ padding: "10px 12px", borderRadius: 12, background: "var(--surfH)", fontSize: 13 }}>
                      <div style={{ display: "flex", justifyContent: "space-between", alignItems: "flex-start", gap: 8, marginBottom: 4 }}>
                        <div style={{ minWidth: 0, flex: 1 }}>
                          <strong style={{ display: "block", overflowWrap: "anywhere", lineHeight: 1.25 }}>{rev.rater?.name}</strong>
                          {rev.rater?.username && (
                            <span style={{ display: "block", fontSize: 11.5, color: "var(--faint)", fontWeight: 500, overflowWrap: "anywhere" }}>@{rev.rater.username}</span>
                          )}
                        </div>
                        <span style={{ color: "#F59E0B", fontWeight: 800, flexShrink: 0 }}>{"★".repeat(rev.score)}</span>
                      </div>
                      {rev.comment && <p style={{ color: "var(--mut)", lineHeight: 1.5 }}>{rev.comment}</p>}
                    </div>
                  ))}
                </div>
              </div>
            )}

            {/* Contact + Send a Message to SUG (wired to real Chat!) */}
            {(selected.email || selected.phone) && (
              <div style={{ display: "grid", gridTemplateColumns: "repeat(auto-fit, minmax(150px, 1fr))", gap: 10, marginBottom: 16 }}>
                {[{ ic: "mail", label: "Email", val: selected.email }, { ic: "phone", label: "Phone", val: selected.phone }]
                  .filter((x) => x.val)
                  .map(({ ic, label, val }) => (
                    <div key={label} style={{ padding: 12, background: "var(--surfA)", borderRadius: 12 }}>
                      <div style={{ display: "flex", alignItems: "center", gap: 6, marginBottom: 3, color: "var(--faint)", fontSize: 10.5, fontWeight: 700, textTransform: "uppercase" }}>
                        <Ic n={ic} s={12} />{label}
                      </div>
                      <div style={{ fontSize: 12.5, fontWeight: 600, overflowWrap: "anywhere" }}>{val}</div>
                    </div>
                  ))}
              </div>
            )}

            <div style={{ display: "flex", gap: 10 }}>
              <button type="button" className="btn btn-navy" style={{ flex: 1 }} onClick={() => openSugChat(selected)} disabled={chatBusy}>
                <Ic n="chat" s={15} />{chatBusy ? "Opening chat…" : "Send a Message to SUG"}
              </button>
              <button type="button" className="btn btn-out" onClick={() => {
                navigator.clipboard?.writeText(`${window.location.origin}/sug?selected=${selected.id}`);
                toast("SUG profile link copied!", "success");
              }}>
                <Ic n="link" s={15} />Share
              </button>
            </div>
          </div>
        </Modal>
      )}
    </div>
  );
}

export default StaffPage;
