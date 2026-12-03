import { useEffect, useMemo, useState } from 'react';
import { useNavigate, useParams } from 'react-router-dom';
import QuestionPage from './QuestionPage';
import { getQuestion } from '../api/questions';
import { Skel } from '../components/ui/shared';
import { useI18n } from '../i18n';
import useSeo from '../hooks/useSeo';
import { UNIVERSITIES, useUniversity } from '../university';

/** Canonical, shareable URL for a post: /q/<id>. Public - guests and Googlebot can read it. */
export default function QuestionRoute({ user, onLogin, toast }) {
  const { id } = useParams();
  const navigate = useNavigate();
  const { t } = useI18n();
  const { uniCode, selectUniversity } = useUniversity();
  const [q, setQ] = useState(null);
  const [state, setState] = useState("loading");

  useEffect(() => {
    let live = true;
    setState("loading");
    getQuestion(id)
      .then((d) => {
        if (!live) return;
        setQ(d);
        setState("ok");
        // If a guest arrives from Google Search on a FUHSA/SAZU question, match its campus theme automatically
        if (!user && d?.university && d.university !== uniCode) {
          selectUniversity(d.university, { markChosen: true });
        }
      })
      .catch((e) => live && setState(e.status === 404 ? "missing" : "error"));
    return () => { live = false; };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [id]);

  const seoConfig = useMemo(() => {
    if (!q) return {};
    const uMeta = UNIVERSITIES[q.university] || UNIVERSITIES[uniCode] || UNIVERSITIES.atbu;
    const slug = q.publicId || q.id || id;
    const canonical = `https://campusnetwork.com.ng/q/${slug}`;
    const cleanTitle = (q.title || `${uMeta.shortName} Student Discussion`).trim();
    const cleanBody = (q.body || "").replace(/\s+/g, " ").trim();
    const desc = (cleanBody || cleanTitle).slice(0, 158);
    const firstImg = (q.media || []).find((m) => m.kind === "image" && m.url)?.url;
    const ansList = (q.answers || []).slice(0, 6).map((a) => ({
      "@type": "Answer",
      text: (a.body || "").replace(/\s+/g, " ").trim(),
      dateCreated: a.createdAt || undefined,
      upvoteCount: a.upvotes || 0,
      author: { "@type": "Person", name: a.user || "CampusNetwork Student" },
    })).filter((a) => a.text);

    const qaEntity = {
      "@type": "Question",
      name: cleanTitle,
      text: cleanBody || cleanTitle,
      answerCount: q.ans ?? ansList.length,
      upvoteCount: Math.max(q.votes || 0, q.likes || 0),
      dateCreated: q.createdAt || undefined,
      author: { "@type": "Person", name: q.user || "CampusNetwork Student" },
    };
    if (ansList.length > 0) {
      qaEntity.acceptedAnswer = ansList[0];
      if (ansList.length > 1) qaEntity.suggestedAnswer = ansList.slice(1);
    }

    return {
      title: `${cleanTitle} — ${uMeta.shortName} | CampusNetwork (Cenet)`,
      description: desc,
      canonical,
      ogType: "article",
      ogImage: firstImg || undefined,
      jsonLd: {
        "@context": "https://schema.org",
        "@type": "QAPage",
        url: canonical,
        mainEntity: qaEntity,
      },
    };
  }, [q, id, uniCode]);

  useSeo(seoConfig);

  return (
    <div style={{ maxWidth: 1100, margin: "0 auto", padding: "24px 16px" }}>
      {state === "loading" && <div className="fcard"><Skel h={22} w="70%" mb={14} /><Skel h={12} mb={8} /><Skel h={12} w="85%" /></div>}
      {state === "missing" && <div className="fcard" style={{ textAlign: "center", padding: 40 }}><h3>{t("feed.postGone")}</h3><button className="btn btn-pri" style={{ marginTop: 16 }} onClick={() => navigate("/feed")}>{t("feed.backToFeed")}</button></div>}
      {state === "error" && <div className="fcard" style={{ textAlign: "center", padding: 40 }} role="alert"><h3>{t("feed.err.load")}</h3><button className="btn btn-pri" style={{ marginTop: 16 }} onClick={() => navigate(0)}>{t("common.retry")}</button></div>}
      {state === "ok" && <QuestionPage q={q} onBack={() => navigate("/feed")} user={user} onLogin={onLogin} toast={toast} />}
    </div>
  );
}
