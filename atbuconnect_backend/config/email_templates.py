"""Branded 600px table-based, inline-CSS, dark-mode-safe HTML email templates (§15.1 & §15.2).

Designed in the clean style of Paystack & Google transactional notifications:
- Hosted Campus Network logo (https://campusnetwork.com.ng/cenet-logo.png)
- Hidden preheader for inbox preview snippets
- Clear headline, formatted paragraphs, auto-styled 6-digit OTP code boxes
- Bulletproof primary button with raw fallback URL underneath
- Brand footer with tagline, 2-line definition (ATBU, FUHSA, SAZU), links,
  "why you received this" line, and optional one-click unsubscribe for marketing broadcasts.
"""

from html import escape
import re

SITE_URL = "https://campusnetwork.com.ng"
LOGO_URL = "https://campusnetwork.com.ng/cenet-logo.png"
SUPPORT_EMAIL = "campusnetworkcenet@gmail.com"
TAGLINE = "Your Campus. Your Community. Your Connection."
DEFINITION = (
    "Campus Network is the official network for students of ATBU, FUHSA and SAZU: "
    "ask questions, download course PDFs, and join communities."
)

_URL_RE = re.compile(r"(https?://[^\s<>\"']+)")
_CODE_RE = re.compile(r"(?:code|otp|token)\s*[:\-]\s*(\d{6})\b", re.IGNORECASE)


def _extract_primary_url(text: str):
    m = _URL_RE.search(text or "")
    return m.group(1).rstrip(".,)") if m else ""


def _extract_otp_code(text: str):
    m = _CODE_RE.search(text or "")
    return m.group(1) if m else ""


def _guess_cta_label(subject: str, url: str) -> str:
    s = (subject or "").lower()
    if "verify" in s and "email" in s:
        return "Verify Email Address"
    if "reset" in s or "password" in s:
        return "Reset Password"
    if "sug" in s:
        return "Open SUG Portal"
    if "verified student" in s or "badge" in s:
        return "View Verified Badge"
    if "ad" in s or "campaign" in s:
        return "Manage Ad Campaign"
    if "welcome" in s:
        return "Open Campus Network"
    return "Open Campus Network" if url else ""


def _default_why_received(is_marketing: bool) -> str:
    if is_marketing:
        return (
            "You received this campus update because you have an account on Campus Network. "
            "You can unsubscribe from promotional emails anytime without affecting essential account notices."
        )
    return (
        "You received this transactional email because of activity on your Campus Network account "
        "(such as sign-up, verification, security, or payment receipts)."
    )


def render_branded_email(
    *,
    subject: str,
    message: str,
    headline: str = "",
    preheader: str = "",
    cta_label: str = "",
    cta_url: str = "",
    image_url: str = "",
    why_received: str = "",
    unsubscribe_url: str = "",
    is_marketing: bool = False,
) -> str:
    """Render a 600px table-based, inline-CSS, dark-mode-safe HTML email."""
    clean_headline = (headline or subject or "Campus Network Update").strip()
    clean_preheader = (preheader or (message or "").replace("\n", " ").strip()[:130]).strip()
    detected_url = (cta_url or _extract_primary_url(message)).strip()
    detected_label = (cta_label or _guess_cta_label(subject, detected_url)).strip()
    otp_code = _extract_otp_code(message)
    why_line = (why_received or _default_why_received(is_marketing)).strip()

    # Format body paragraphs safely while turning inline URLs into clickable links
    paragraphs = [p.strip() for p in re.split(r"\n\s*\n", (message or "").strip()) if p.strip()]
    body_blocks = []
    for p in paragraphs:
        escaped = escape(p).replace("\n", "<br />")
        escaped = _URL_RE.sub(
            r'<a href="\1" style="color:#2563EB;text-decoration:underline;word-break:break-all;">\1</a>',
            escaped,
        )
        body_blocks.append(
            f'<p style="margin:0 0 14px 0;font-family:-apple-system,BlinkMacSystemFont,\'Segoe UI\',Roboto,Helvetica,Arial,sans-serif;'
            f'font-size:15px;line-height:1.6;color:#334155;">{escaped}</p>'
        )

    otp_html = ""
    if otp_code:
        otp_html = (
            '<tr><td style="padding:4px 0 18px 0;" align="center">'
            '<div style="display:inline-block;padding:14px 28px;border-radius:12px;'
            'background-color:#EFF6FF;border:1px solid #BFDBFE;font-family:\'SFMono-Regular\',Consolas,monospace;'
            'font-size:28px;font-weight:800;letter-spacing:8px;color:#0A1730;">'
            f'{escape(otp_code)}</div>'
            '</td></tr>'
        )

    hero_img_html = ""
    if image_url:
        safe_img = escape(image_url.strip())
        hero_img_html = (
            '<tr><td style="padding:0 0 18px 0;">'
            f'<img src="{safe_img}" alt="" width="520" style="display:block;width:100%;max-width:520px;height:auto;border-radius:12px;border:0;" />'
            '</td></tr>'
        )

    cta_html = ""
    if detected_url and detected_label:
        safe_url = escape(detected_url)
        safe_lbl = escape(detected_label)
        cta_html = (
            '<tr><td style="padding:8px 0 10px 0;" align="left">'
            '<table role="presentation" cellspacing="0" cellpadding="0" border="0"><tr>'
            '<td style="border-radius:10px;background-color:#0A1730;">'
            f'<a href="{safe_url}" target="_blank" style="display:inline-block;padding:13px 26px;'
            'font-family:-apple-system,BlinkMacSystemFont,\'Segoe UI\',Roboto,Helvetica,Arial,sans-serif;'
            'font-size:15px;font-weight:700;color:#FFFFFF;text-decoration:none;border-radius:10px;">'
            f'{safe_lbl}</a>'
            '</td></tr></table>'
            '</td></tr>'
            '<tr><td style="padding:4px 0 8px 0;">'
            '<p style="margin:0;font-family:-apple-system,BlinkMacSystemFont,\'Segoe UI\',Roboto,Helvetica,Arial,sans-serif;'
            'font-size:12px;line-height:1.5;color:#64748B;">If the button above does not work, copy and paste this link:<br />'
            f'<a href="{safe_url}" style="color:#2563EB;word-break:break-all;">{safe_url}</a></p>'
            '</td></tr>'
        )

    unsub_html = ""
    if unsubscribe_url:
        safe_unsub = escape(unsubscribe_url)
        unsub_html = (
            f' &middot; <a href="{safe_unsub}" style="color:#64748B;text-decoration:underline;">Unsubscribe from promotional emails</a>'
        )

    return f"""<!DOCTYPE html>
<html lang="en" xmlns="http://www.w3.org/1999/xhtml">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width,initial-scale=1" />
  <meta name="color-scheme" content="light dark" />
  <meta name="supported-color-schemes" content="light dark" />
  <title>{escape(clean_headline)}</title>
</head>
<body style="margin:0;padding:0;background-color:#F1F5F9;-webkit-text-size-adjust:100%;-ms-text-size-adjust:100%;">
  <div style="display:none;max-height:0;overflow:hidden;opacity:0;mso-hide:all;">{escape(clean_preheader)}</div>
  <table role="presentation" width="100%" cellspacing="0" cellpadding="0" border="0" style="background-color:#F1F5F9;padding:24px 12px;">
    <tr>
      <td align="center">
        <table role="presentation" width="600" cellspacing="0" cellpadding="0" border="0" style="width:100%;max-width:600px;background-color:#FFFFFF;border-radius:16px;overflow:hidden;border:1px solid #E2E8F0;">
          <!-- Brand Header -->
          <tr>
            <td style="background-color:#0A1730;padding:22px 32px;">
              <table role="presentation" width="100%" cellspacing="0" cellpadding="0" border="0">
                <tr>
                  <td width="44" valign="middle">
                    <img src="{LOGO_URL}" alt="Campus Network" width="38" height="38" style="display:block;width:38px;height:38px;border-radius:8px;border:0;" />
                  </td>
                  <td valign="middle" style="padding-left:10px;">
                    <div style="font-family:-apple-system,BlinkMacSystemFont,'Segoe UI',Roboto,Helvetica,Arial,sans-serif;font-size:18px;font-weight:800;color:#FFFFFF;letter-spacing:-0.01em;">
                      Campus Network <span style="font-weight:500;color:#93C5FD;font-size:13px;">(CNET)</span>
                    </div>
                  </td>
                </tr>
              </table>
            </td>
          </tr>
          <tr>
            <td style="height:4px;background-color:#2563EB;font-size:0;line-height:0;">&nbsp;</td>
          </tr>

          <!-- Main Content -->
          <tr>
            <td style="padding:30px 32px 24px 32px;">
              <table role="presentation" width="100%" cellspacing="0" cellpadding="0" border="0">
                <tr>
                  <td style="padding:0 0 14px 0;">
                    <h1 style="margin:0;font-family:-apple-system,BlinkMacSystemFont,'Segoe UI',Roboto,Helvetica,Arial,sans-serif;font-size:22px;line-height:1.3;font-weight:800;color:#0F172A;letter-spacing:-0.02em;">
                      {escape(clean_headline)}
                    </h1>
                  </td>
                </tr>
                {hero_img_html}
                <tr>
                  <td>
                    {"".join(body_blocks)}
                  </td>
                </tr>
                {otp_html}
                {cta_html}
              </table>
            </td>
          </tr>

          <!-- Brand Footer -->
          <tr>
            <td style="background-color:#F8FAFC;border-top:1px solid #E2E8F0;padding:22px 32px;">
              <p style="margin:0 0 6px 0;font-family:-apple-system,BlinkMacSystemFont,'Segoe UI',Roboto,Helvetica,Arial,sans-serif;font-size:13px;font-weight:800;color:#0F172A;">
                {TAGLINE}
              </p>
              <p style="margin:0 0 12px 0;font-family:-apple-system,BlinkMacSystemFont,'Segoe UI',Roboto,Helvetica,Arial,sans-serif;font-size:12.5px;line-height:1.55;color:#475569;">
                {DEFINITION}
              </p>
              <p style="margin:0 0 10px 0;font-family:-apple-system,BlinkMacSystemFont,'Segoe UI',Roboto,Helvetica,Arial,sans-serif;font-size:12px;color:#64748B;">
                <a href="{SITE_URL}" style="color:#2563EB;text-decoration:none;font-weight:600;">campusnetwork.com.ng</a>
                &nbsp;&middot;&nbsp;
                <a href="mailto:{SUPPORT_EMAIL}" style="color:#2563EB;text-decoration:none;font-weight:600;">{SUPPORT_EMAIL}</a>
                {unsub_html}
              </p>
              <p style="margin:0;font-family:-apple-system,BlinkMacSystemFont,'Segoe UI',Roboto,Helvetica,Arial,sans-serif;font-size:11.5px;line-height:1.5;color:#94A3B8;">
                {escape(why_line)}
              </p>
            </td>
          </tr>
        </table>
      </td>
    </tr>
  </table>
</body>
</html>"""
