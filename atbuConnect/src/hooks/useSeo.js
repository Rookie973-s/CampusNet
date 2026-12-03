import { useEffect } from "react";

const SITE_ORIGIN = "https://campusnetwork.com.ng";
const DEFAULT_TITLE = "CampusNetwork (Cenet) — Campus Network for ATBU, FUHSA & SAZU Students";
const DEFAULT_DESC =
  "CampusNetwork (Cenet) is the official Campus Network for Bauchi State university students — ATBU Bauchi, FUHSA Azare, and Sa'adu Zungur University (SAZU). Ask campus questions, read student answers, download lecture PDFs, and join communities.";
const DEFAULT_IMAGE = `${SITE_ORIGIN}/cenet-logo.png`;

const CRAWLER_RE =
  /googlebot|bingbot|yandex|duckduckbot|baiduspider|slurp|applebot|facebookexternalhit|twitterbot|whatsapp|linkedinbot|telegrambot|discordbot|petalbot|semrushbot|ahrefsbot|gptbot|oai-searchbot|perplexitybot/i;

export function isSearchCrawler() {
  if (typeof navigator === "undefined") return false;
  return CRAWLER_RE.test(navigator.userAgent || "");
}

function upsertMeta(selector, attrName, attrValue, content) {
  if (typeof document === "undefined" || !content) return;
  let el = document.head.querySelector(selector);
  if (!el) {
    el = document.createElement("meta");
    el.setAttribute(attrName, attrValue);
    document.head.appendChild(el);
  }
  el.setAttribute("content", content);
}

function upsertCanonical(href) {
  if (typeof document === "undefined" || !href) return;
  let link = document.head.querySelector('link[rel="canonical"]');
  if (!link) {
    link = document.createElement("link");
    link.setAttribute("rel", "canonical");
    document.head.appendChild(link);
  }
  link.setAttribute("href", href);
}

/**
 * Dynamically updates page <title>, meta description, Open Graph/Twitter cards,
 * canonical link, and page-specific JSON-LD structured data (e.g. QAPage for questions).
 */
export default function useSeo({
  title,
  description,
  canonical,
  ogType = "website",
  ogImage = DEFAULT_IMAGE,
  jsonLd = null,
} = {}) {
  const jsonLdStr = jsonLd ? JSON.stringify(jsonLd) : "";

  useEffect(() => {
    const finalTitle = title || DEFAULT_TITLE;
    const finalDesc = description || DEFAULT_DESC;
    const finalCanonical = canonical || `${SITE_ORIGIN}${window.location.pathname}`;
    const finalImg = ogImage || DEFAULT_IMAGE;

    document.title = finalTitle;
    upsertMeta('meta[name="description"]', "name", "description", finalDesc);
    upsertMeta('meta[property="og:title"]', "property", "og:title", finalTitle);
    upsertMeta('meta[property="og:description"]', "property", "og:description", finalDesc);
    upsertMeta('meta[property="og:type"]', "property", "og:type", ogType);
    upsertMeta('meta[property="og:url"]', "property", "og:url", finalCanonical);
    upsertMeta('meta[property="og:image"]', "property", "og:image", finalImg);
    upsertMeta('meta[name="twitter:title"]', "name", "twitter:title", finalTitle);
    upsertMeta('meta[name="twitter:description"]', "name", "twitter:description", finalDesc);
    upsertMeta('meta[name="twitter:image"]', "name", "twitter:image", finalImg);
    upsertCanonical(finalCanonical);

    const existing = document.getElementById("cn-page-jsonld");
    if (jsonLdStr) {
      const script = existing || document.createElement("script");
      script.id = "cn-page-jsonld";
      script.type = "application/ld+json";
      script.textContent = jsonLdStr;
      if (!existing) document.head.appendChild(script);
    } else if (existing) {
      existing.remove();
    }

    return () => {
      const el = document.getElementById("cn-page-jsonld");
      if (el) el.remove();
    };
  }, [title, description, canonical, ogType, ogImage, jsonLdStr]);
}
