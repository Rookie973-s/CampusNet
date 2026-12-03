"""Search Engine Optimization (SEO) views for CampusNetwork (Cenet).

Provides Quora/Reddit-grade crawlable HTML + Google QAPage/DiscussionForumPosting
JSON-LD structured data and a live XML sitemap covering every public question,
community, and university hub across ATBU, FUHSA, and SAZU.

Served to search engine crawlers and social link preview bots via Vercel rewrites
(`atbuConnect/vercel.json`) while human browsers receive the interactive React SPA
with identical titles, questions, answers, and canonical URLs.
"""

from __future__ import annotations

import html
import json
import re
from xml.sax.saxutils import escape as xml_escape

from django.http import HttpResponse
from django.utils import timezone
from django.views.decorators.cache import cache_page

from communities.models import Community, CommunityPost
from departments.models import Department
from departments.tenancy import UNIVERSITY_CATALOG, normalize_university
from questions.models import Answer, Question

SITE_ORIGIN = "https://campusnetwork.com.ng"
DEFAULT_OG_IMAGE = f"{SITE_ORIGIN}/cenet-logo.png"

_UNI_META = {u["code"]: u for u in UNIVERSITY_CATALOG}
_HTML_TAG_RE = re.compile(r"<[^>]+>")
_WS_RE = re.compile(r"\s+")


def _clean_text(raw: str, max_len: int = 0) -> str:
    txt = _HTML_TAG_RE.sub(" ", str(raw or ""))
    txt = html.unescape(txt)
    txt = _WS_RE.sub(" ", txt).strip()
    if max_len and len(txt) > max_len:
        txt = txt[: max_len - 1].rstrip(" ,;:-") + "…"
    return txt


def _esc(value: str) -> str:
    return html.escape(str(value or ""), quote=True)


def _json_ld_tag(payload: dict) -> str:
    # Escape closing script tags safely inside JSON-LD
    raw = json.dumps(payload, ensure_ascii=False).replace("</", "<\\/")
    return f'<script type="application/ld+json">{raw}</script>'


def _abs_media_url(request, url: str | None) -> str:
    if not url:
        return DEFAULT_OG_IMAGE
    u = str(url).strip()
    if u.startswith("https://"):
        return u
    if u.startswith("http://"):
        return "https://" + u[len("http://"):]
    if u.startswith("/"):
        return f"https://api.campusnetwork.com.ng{u}"
    return DEFAULT_OG_IMAGE


def _render_seo_html(
    *,
    title: str,
    description: str,
    canonical_url: str,
    body_html: str,
    json_ld_list: list[dict],
    og_type: str = "website",
    og_image: str = DEFAULT_OG_IMAGE,
    keywords: str = "",
    status: int = 200,
) -> HttpResponse:
    ld_scripts = "\n    ".join(_json_ld_tag(obj) for obj in json_ld_list)
    kw_tag = f'\n    <meta name="keywords" content="{_esc(keywords)}" />' if keywords else ""
    doc = f"""<!doctype html>
<html lang="en">
  <head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>{_esc(title)}</title>
    <meta name="description" content="{_esc(description)}" />{kw_tag}
    <meta name="robots" content="index, follow, max-image-preview:large, max-snippet:-1, max-video-preview:-1" />
    <meta name="author" content="CampusNetwork (Cenet)" />
    <link rel="canonical" href="{_esc(canonical_url)}" />
    <link rel="icon" type="image/png" href="{DEFAULT_OG_IMAGE}" />

    <meta property="og:site_name" content="CampusNetwork (Cenet)" />
    <meta property="og:type" content="{_esc(og_type)}" />
    <meta property="og:title" content="{_esc(title)}" />
    <meta property="og:description" content="{_esc(description)}" />
    <meta property="og:url" content="{_esc(canonical_url)}" />
    <meta property="og:image" content="{_esc(og_image)}" />
    <meta property="og:locale" content="en_NG" />

    <meta name="twitter:card" content="summary_large_image" />
    <meta name="twitter:title" content="{_esc(title)}" />
    <meta name="twitter:description" content="{_esc(description)}" />
    <meta name="twitter:image" content="{_esc(og_image)}" />

    {ld_scripts}
    <style>
      body{{font-family:system-ui,-apple-system,Segoe UI,Roboto,sans-serif;max-width:860px;margin:0 auto;padding:24px 16px;line-height:1.65;color:#0f172a;background:#f8fafc}}
      header{{display:flex;flex-wrap:wrap;gap:12px;align-items:center;justify-content:space-between;padding-bottom:16px;border-bottom:1px solid #e2e8f0;margin-bottom:24px}}
      header a{{color:#1d4ed8;text-decoration:none;font-weight:700}}
      article,section{{background:#fff;border:1px solid #e2e8f0;border-radius:14px;padding:20px;margin-bottom:18px}}
      h1{{font-size:1.7rem;line-height:1.25;margin:0 0 10px}}
      h2{{font-size:1.2rem;margin:0 0 10px}}
      .meta{{color:#475569;font-size:.9rem;margin-bottom:12px}}
      .ans{{border-top:1px solid #e2e8f0;padding-top:14px;margin-top:14px}}
      ul{{padding-left:20px}}
      li{{margin-bottom:8px}}
      footer{{margin-top:28px;font-size:.85rem;color:#64748b;border-top:1px solid #e2e8f0;padding-top:14px}}
    </style>
  </head>
  <body>
    <header>
      <a href="{SITE_ORIGIN}/">CampusNetwork (Cenet) — Campus Network Nigeria</a>
      <nav aria-label="Primary">
        <a href="{SITE_ORIGIN}/feed">Student Feed</a> ·
        <a href="{SITE_ORIGIN}/campus/atbu">ATBU</a> ·
        <a href="{SITE_ORIGIN}/campus/fuhsa">FUHSA</a> ·
        <a href="{SITE_ORIGIN}/campus/sazu">SAZU</a> ·
        <a href="{SITE_ORIGIN}/communities">Communities</a> ·
        <a href="{SITE_ORIGIN}/about">About</a>
      </nav>
    </header>
    <main>
      {body_html}
    </main>
    <footer>
      <p>CampusNetwork (Cenet) — Your Campus. Your Community. Your Connection. Serving students across ATBU Bauchi, FUHSA Azare, and Sa'adu Zungur University (SAZU).</p>
      <p>Contact: <a href="mailto:campusnetworkcenet@gmail.com">campusnetworkcenet@gmail.com</a></p>
    </footer>
  </body>
</html>"""
    resp = HttpResponse(doc, content_type="text/html; charset=utf-8", status=status)
    resp["Cache-Control"] = "public, max-age=300, s-maxage=600"
    resp["Vary"] = "User-Agent"
    return resp


def _website_org_graph() -> dict:
    return {
        "@context": "https://schema.org",
        "@graph": [
            {
                "@type": "WebSite",
                "@id": f"{SITE_ORIGIN}/#website",
                "name": "CampusNetwork",
                "alternateName": ["Campus Network", "Cenet", "CNET", "CampusNetwork Nigeria"],
                "url": f"{SITE_ORIGIN}/",
                "inLanguage": "en-NG",
                "potentialAction": {
                    "@type": "SearchAction",
                    "target": f"{SITE_ORIGIN}/feed?search={{search_term_string}}",
                    "query-input": "required name=search_term_string",
                },
            },
            {
                "@type": "Organization",
                "@id": f"{SITE_ORIGIN}/#organization",
                "name": "CampusNetwork (Cenet)",
                "alternateName": ["Campus Network", "Cenet", "CNET", "CampusNetwork"],
                "url": f"{SITE_ORIGIN}/",
                "logo": {
                    "@type": "ImageObject",
                    "url": DEFAULT_OG_IMAGE,
                },
                "email": "campusnetworkcenet@gmail.com",
                "description": (
                    "CampusNetwork (Cenet) is Nigeria's Bauchi State university student Q&A network, "
                    "academic PDF library, campus communities hub, and SUG directory for ATBU, FUHSA Azare, and SAZU."
                ),
                "areaServed": {"@type": "Place", "name": "Bauchi State, Nigeria"},
            },
        ],
    }


def sitemap_xml_view(request):
    """GET /api/seo/sitemap.xml — Live dynamic XML sitemap for Google Search Console."""
    today = timezone.now().strftime("%Y-%m-%d")
    urls = [
        (f"{SITE_ORIGIN}/", today, "daily", "1.0"),
        (f"{SITE_ORIGIN}/feed", today, "hourly", "0.95"),
        (f"{SITE_ORIGIN}/campus/atbu", today, "hourly", "0.95"),
        (f"{SITE_ORIGIN}/campus/fuhsa", today, "hourly", "0.95"),
        (f"{SITE_ORIGIN}/campus/sazu", today, "hourly", "0.95"),
        (f"{SITE_ORIGIN}/communities", today, "daily", "0.85"),
        (f"{SITE_ORIGIN}/sug", today, "weekly", "0.75"),
        (f"{SITE_ORIGIN}/about", today, "monthly", "0.65"),
    ]

    # Include up to 5,000 most recent public student questions across ALL 3 universities
    questions = (
        Question.objects.exclude(public_id="")
        .exclude(public_id__isnull=True)
        .only("public_id", "updated_at", "created_at")
        .order_by("-created_at")[:5000]
    )
    for q in questions:
        lm = (q.updated_at or q.created_at).strftime("%Y-%m-%d")
        urls.append((f"{SITE_ORIGIN}/q/{q.public_id}", lm, "weekly", "0.85"))

    # Include all public communities across ALL 3 universities
    communities = (
        Community.objects.filter(visibility=Community.Visibility.PUBLIC)
        .only("slug", "updated_at", "created_at")
        .order_by("-created_at")[:1000]
    )
    for c in communities:
        lm = (c.updated_at or c.created_at).strftime("%Y-%m-%d")
        urls.append((f"{SITE_ORIGIN}/communities/{c.slug}", lm, "daily", "0.75"))

    lines = ['<?xml version="1.0" encoding="UTF-8"?>', '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">']
    for loc, lastmod, freq, prio in urls:
        lines.append(
            f"  <url><loc>{xml_escape(loc)}</loc><lastmod>{lastmod}</lastmod>"
            f"<changefreq>{freq}</changefreq><priority>{prio}</priority></url>"
        )
    lines.append("</urlset>")

    resp = HttpResponse("\n".join(lines), content_type="application/xml; charset=utf-8")
    resp["Cache-Control"] = "public, max-age=300, s-maxage=600"
    return resp


def seo_question_view(request, lookup: str):
    """GET /api/seo/q/<public_id>/ — Quora/Reddit-style SSR HTML + QAPage JSON-LD for a single question."""
    key = str(lookup or "").strip()
    qs = Question.objects.select_related("author", "department").prefetch_related("tags", "media")
    q = qs.filter(public_id=key).first()
    if q is None and key.isdigit():
        q = qs.filter(pk=int(key)).first()
    if q is None:
        return _render_seo_html(
            title="Question Not Found — CampusNetwork (Cenet)",
            description="This campus discussion could not be found on CampusNetwork (Cenet).",
            canonical_url=f"{SITE_ORIGIN}/feed",
            body_html="<article><h1>Discussion Not Found</h1><p>This post may have been removed. <a href='https://campusnetwork.com.ng/feed'>Browse live campus discussions on CampusNetwork (Cenet)</a>.</p></article>",
            json_ld_list=[_website_org_graph()],
            status=404,
        )

    uni = _UNI_META.get(q.university, _UNI_META["atbu"])
    uni_short = uni["short_name"]
    uni_name = uni["name"]
    dept_name = q.department.name if q.department else "General Campus"
    public_id = q.public_id or str(q.pk)
    canonical = f"{SITE_ORIGIN}/q/{public_id}"

    q_title = _clean_text(q.title, 180) or f"{uni_short} Student Discussion"
    q_body = _clean_text(q.body)
    answers = list(
        Answer.objects.filter(question=q)
        .select_related("author")
        .order_by("-created_at")[:30]
    )
    answer_count = len(answers)
    upvotes = q.votes_set.filter(direction="up").count()
    likes = q.likes_set.count()
    author_name = (q.author.display_name if q.author else "CampusNetwork Student")

    # Meta description combines question + top answer snippet (just like Quora & Reddit)
    if answers:
        top_ans = _clean_text(answers[0].body, 140)
        desc = _clean_text(f"{q_body[:110]} — Top student answer on {uni_short} CampusNetwork (Cenet): {top_ans}", 160)
    else:
        desc = _clean_text(
            f"{q_body or q_title} — Asked by {uni_short} ({uni_name}) students in {dept_name} on CampusNetwork (Cenet).",
            160,
        )

    og_img = DEFAULT_OG_IMAGE
    first_media = next((m for m in q.media.all() if m.kind == "image" and m.file), None)
    if first_media is not None:
        try:
            og_img = _abs_media_url(request, first_media.file.url)
        except Exception:
            og_img = DEFAULT_OG_IMAGE

    # Google QAPage structured data (exact schema used by Quora/Reddit/StackOverflow)
    suggested_answers = []
    for idx, ans in enumerate(answers[:10]):
        ans_text = _clean_text(ans.body, 2000)
        if not ans_text:
            continue
        ans_author = ans.author.display_name if ans.author else "CampusNetwork Student"
        ans_up = ans.votes_set.filter(direction="up").count()
        suggested_answers.append({
            "@type": "Answer",
            "text": ans_text,
            "dateCreated": ans.created_at.isoformat(),
            "upvoteCount": ans_up,
            "url": f"{canonical}#answer-{ans.pk}",
            "author": {"@type": "Person", "name": ans_author},
        })

    qa_entity = {
        "@type": "Question",
        "name": q_title,
        "text": q_body or q_title,
        "answerCount": answer_count,
        "upvoteCount": max(upvotes, likes),
        "dateCreated": q.created_at.isoformat(),
        "dateModified": (q.updated_at or q.created_at).isoformat(),
        "author": {"@type": "Person", "name": author_name},
        "inLanguage": "en-NG",
    }
    if suggested_answers:
        qa_entity["acceptedAnswer"] = suggested_answers[0]
        if len(suggested_answers) > 1:
            qa_entity["suggestedAnswer"] = suggested_answers[1:]

    qa_schema = {
        "@context": "https://schema.org",
        "@type": "QAPage",
        "url": canonical,
        "mainEntity": qa_entity,
    }
    breadcrumb_schema = {
        "@context": "https://schema.org",
        "@type": "BreadcrumbList",
        "itemListElement": [
            {"@type": "ListItem", "position": 1, "name": "CampusNetwork (Cenet)", "item": f"{SITE_ORIGIN}/"},
            {"@type": "ListItem", "position": 2, "name": uni_short, "item": f"{SITE_ORIGIN}/campus/{q.university}"},
            {"@type": "ListItem", "position": 3, "name": q_title, "item": canonical},
        ],
    }

    # Related questions for internal crawl graph
    related = (
        Question.objects.filter(university=q.university)
        .exclude(pk=q.pk)
        .exclude(public_id="")
        .only("public_id", "title", "created_at")
        .order_by("-created_at")[:8]
    )
    answers_html = "".join(
        f'<div class="ans" id="answer-{a.pk}"><div class="meta"><strong>{_esc(a.author.display_name if a.author else "Student")}</strong> · {a.created_at.strftime("%b %d, %Y")}</div><p>{_esc(_clean_text(a.body, 3000))}</p></div>'
        for a in answers
    ) or "<p>No answers yet — be the first student to reply on CampusNetwork (Cenet).</p>"

    related_html = "".join(
        f'<li><a href="{SITE_ORIGIN}/q/{_esc(r.public_id)}">{_esc(_clean_text(r.title, 140))}</a></li>'
        for r in related
    )
    tags_list = [t.name for t in q.tags.all()]
    keywords = ", ".join(
        [uni_short, uni_name, dept_name, "CampusNetwork", "Campus Network", "Cenet"] + tags_list
    )

    body_html = f"""
      <article>
        <div class="meta">
          <a href="{SITE_ORIGIN}/campus/{_esc(q.university)}">{_esc(uni_name)} ({_esc(uni_short)})</a>
          · {_esc(dept_name)} · Asked by <strong>{_esc(author_name)}</strong>
          · {q.created_at.strftime("%B %d, %Y")}
        </div>
        <h1>{_esc(q_title)}</h1>
        <p>{_esc(q_body)}</p>
        <p class="meta">{answer_count} answer{"s" if answer_count != 1 else ""} · {likes} likes · {q.views} views</p>
      </article>
      <section>
        <h2>Student Answers &amp; Discussion ({answer_count})</h2>
        {answers_html}
      </section>
      <section>
        <h2>More {_esc(uni_short)} Discussions on CampusNetwork (Cenet)</h2>
        <ul>{related_html}</ul>
      </section>
    """
    return _render_seo_html(
        title=f"{q_title} — {uni_short} | CampusNetwork (Cenet)",
        description=desc,
        canonical_url=canonical,
        body_html=body_html,
        json_ld_list=[qa_schema, breadcrumb_schema, _website_org_graph()],
        og_type="article",
        og_image=og_img,
        keywords=keywords,
    )


def seo_community_view(request, slug: str):
    """GET /api/seo/community/<slug>/ — Crawlable SSR HTML for public campus communities."""
    comm = (
        Community.objects.filter(slug=slug, visibility=Community.Visibility.PUBLIC)
        .select_related("creator")
        .first()
    )
    if comm is None:
        return _render_seo_html(
            title="Community Not Found — CampusNetwork (Cenet)",
            description="Explore student communities on CampusNetwork (Cenet) for ATBU, FUHSA, and SAZU.",
            canonical_url=f"{SITE_ORIGIN}/communities",
            body_html="<article><h1>Community Not Found</h1><p><a href='https://campusnetwork.com.ng/communities'>Browse all CampusNetwork communities</a>.</p></article>",
            json_ld_list=[_website_org_graph()],
            status=404,
        )

    uni = _UNI_META.get(comm.university, _UNI_META["atbu"])
    uni_short = uni["short_name"]
    canonical = f"{SITE_ORIGIN}/communities/{comm.slug}"
    desc = _clean_text(comm.description, 160) or f"Join {comm.name} on {uni_short} CampusNetwork (Cenet)."
    posts = list(
        CommunityPost.objects.filter(community=comm)
        .select_related("author")
        .order_by("-created_at")[:20]
    )
    posts_html = "".join(
        f'<div class="ans"><div class="meta"><strong>{_esc(p.author.display_name if p.author else comm.name)}</strong> · {p.created_at.strftime("%b %d, %Y")}</div>'
        f'{"<h3>" + _esc(_clean_text(p.title, 160)) + "</h3>" if p.title else ""}'
        f'<p>{_esc(_clean_text(p.body, 600))}</p></div>'
        for p in posts
    ) or "<p>Join this community on CampusNetwork (Cenet) to see updates and connect with members.</p>"

    schema = {
        "@context": "https://schema.org",
        "@type": "CollectionPage",
        "name": f"{comm.name} ({uni_short}) — CampusNetwork (Cenet)",
        "description": desc,
        "url": canonical,
    }
    body_html = f"""
      <article>
        <div class="meta"><a href="{SITE_ORIGIN}/campus/{_esc(comm.university)}">{_esc(uni["name"])} ({_esc(uni_short)})</a> · {_esc(comm.category)}</div>
        <h1>{_esc(comm.name)}</h1>
        <p>{_esc(_clean_text(comm.description, 1000))}</p>
      </article>
      <section>
        <h2>Recent Community Updates</h2>
        {posts_html}
      </section>
    """
    return _render_seo_html(
        title=f"{comm.name} — {uni_short} Community | CampusNetwork (Cenet)",
        description=desc,
        canonical_url=canonical,
        body_html=body_html,
        json_ld_list=[schema, _website_org_graph()],
        keywords=f"{comm.name}, {uni_short}, {uni['name']}, CampusNetwork, Campus Network, Cenet",
    )


def seo_campus_view(request, code: str):
    """GET /api/seo/campus/<code>/ — Dedicated SEO landing page for ATBU, FUHSA, or SAZU."""
    uni_code = normalize_university(code)
    uni = _UNI_META[uni_code]
    uni_short = uni["short_name"]
    uni_name = uni["name"]
    canonical = f"{SITE_ORIGIN}/campus/{uni_code}"

    faculties = list(Department.objects.filter(university=uni_code).order_by("order", "name"))
    questions = list(
        Question.objects.filter(university=uni_code)
        .exclude(public_id="")
        .select_related("department", "author")
        .order_by("-created_at")[:40]
    )
    communities = list(
        Community.objects.filter(university=uni_code, visibility=Community.Visibility.PUBLIC)
        .order_by("-is_official", "-created_at")[:15]
    )

    fac_html = "".join(f"<li>{_esc(f.name)}</li>" for f in faculties)
    q_html = "".join(
        f'<li><a href="{SITE_ORIGIN}/q/{_esc(q.public_id)}"><strong>{_esc(_clean_text(q.title, 160))}</strong></a>'
        f' — {_esc(_clean_text(q.body, 140))}</li>'
        for q in questions
    ) or "<li>Ask the first question on this campus!</li>"
    c_html = "".join(
        f'<li><a href="{SITE_ORIGIN}/communities/{_esc(c.slug)}">{_esc(c.name)}</a> — {_esc(_clean_text(c.description, 120))}</li>'
        for c in communities
    )

    item_list_schema = {
        "@context": "https://schema.org",
        "@type": "ItemList",
        "name": f"{uni_short} Student Questions & Discussions on CampusNetwork (Cenet)",
        "itemListElement": [
            {
                "@type": "ListItem",
                "position": idx,
                "url": f"{SITE_ORIGIN}/q/{q.public_id}",
                "name": _clean_text(q.title, 160),
            }
            for idx, q in enumerate(questions[:25], start=1)
        ],
    }

    body_html = f"""
      <article>
        <h1>{uni_short} Student Hub — {uni_name} | CampusNetwork (Cenet)</h1>
        <p>{_esc(uni["tagline"])} Ask questions about {_esc(uni_short)} admission, exams, faculties, hostels, and past questions, download course PDFs, and connect with verified {_esc(uni_short)} SUG representatives.</p>
      </article>
      <section>
        <h2>Latest {_esc(uni_short)} Student Questions &amp; Answers</h2>
        <ul>{q_html}</ul>
      </section>
      <section>
        <h2>{_esc(uni_short)} Faculties on CampusNetwork</h2>
        <ul>{fac_html}</ul>
      </section>
      <section>
        <h2>{_esc(uni_short)} Student Communities</h2>
        <ul>{c_html}</ul>
      </section>
    """
    return _render_seo_html(
        title=f"{uni_short} Student Questions, Past Questions & Community — CampusNetwork (Cenet)",
        description=f"Official {uni_name} ({uni_short}) student Q&A hub on CampusNetwork (Cenet). Read student answers on admission, exams, faculties, PDF library, and SUG updates in {uni['location']}.",
        canonical_url=canonical,
        body_html=body_html,
        json_ld_list=[item_list_schema, _website_org_graph()],
        keywords=f"{uni_short}, {uni_name}, {uni_short} admission, {uni_short} past questions, CampusNetwork, Campus Network, Cenet",
    )


def seo_home_or_feed_view(request, mode: str = "home"):
    """GET /api/seo/home/ & /api/seo/feed/ — Crawlable hub listing all 3 universities & recent discussions."""
    is_feed = mode == "feed"
    canonical = f"{SITE_ORIGIN}/feed" if is_feed else f"{SITE_ORIGIN}/"
    questions = list(
        Question.objects.exclude(public_id="")
        .select_related("department")
        .order_by("-created_at")[:50]
    )
    communities = list(
        Community.objects.filter(visibility=Community.Visibility.PUBLIC)
        .order_by("-is_official", "-created_at")[:18]
    )

    q_html = "".join(
        f'<li><a href="{SITE_ORIGIN}/q/{_esc(q.public_id)}"><strong>[{_esc(q.university.upper())}] {_esc(_clean_text(q.title, 160))}</strong></a>'
        f' — {_esc(_clean_text(q.body, 150))}</li>'
        for q in questions
    )
    c_html = "".join(
        f'<li><a href="{SITE_ORIGIN}/communities/{_esc(c.slug)}">{_esc(c.name)} ({_esc(c.university.upper())})</a></li>'
        for c in communities
    )

    item_list_schema = {
        "@context": "https://schema.org",
        "@type": "ItemList",
        "name": "Trending Nigerian Campus Discussions on CampusNetwork (Cenet)",
        "itemListElement": [
            {
                "@type": "ListItem",
                "position": idx,
                "url": f"{SITE_ORIGIN}/q/{q.public_id}",
                "name": _clean_text(q.title, 160),
            }
            for idx, q in enumerate(questions[:30], start=1)
        ],
    }

    title = (
        "Campus Feed — Student Questions & Discussions | CampusNetwork (Cenet)"
        if is_feed
        else "CampusNetwork (Cenet) — Campus Network for ATBU, FUHSA & SAZU Students"
    )
    desc = (
        "CampusNetwork (Cenet) is the official Campus Network for Bauchi State university students — "
        "ATBU Bauchi, FUHSA Azare, and Sa'adu Zungur University (SAZU). Ask campus questions, read real student answers, download lecture PDFs, and join student communities."
    )
    body_html = f"""
      <article>
        <h1>CampusNetwork (Cenet) — Your Campus. Your Community. Your Connection.</h1>
        <p>Welcome to <strong>CampusNetwork (Cenet)</strong>, the student Q&amp;A network, academic PDF library, and campus community platform connecting students across <strong>Abubakar Tafawa Balewa University (ATBU Bauchi)</strong>, <strong>Federal University of Health Sciences, Azare (FUHSA)</strong>, and <strong>Sa'adu Zungur University (SAZU Gadau)</strong>.</p>
        <p>
          <a href="{SITE_ORIGIN}/campus/atbu">Explore ATBU Bauchi Hub</a> ·
          <a href="{SITE_ORIGIN}/campus/fuhsa">Explore FUHSA Azare Hub</a> ·
          <a href="{SITE_ORIGIN}/campus/sazu">Explore SAZU Gadau Hub</a>
        </p>
      </article>
      <section>
        <h2>Recent Student Questions &amp; Campus Discussions</h2>
        <ul>{q_html}</ul>
      </section>
      <section>
        <h2>Active Student Communities</h2>
        <ul>{c_html}</ul>
      </section>
    """
    return _render_seo_html(
        title=title,
        description=desc,
        canonical_url=canonical,
        body_html=body_html,
        json_ld_list=[_website_org_graph(), item_list_schema],
        keywords="CampusNetwork, Campus Network, Cenet, CNET, ATBU Bauchi, FUHSA Azare, SAZU Gadau, Bauchi State universities, Nigerian student Q&A, ATBU admission, ATBU past questions",
    )
