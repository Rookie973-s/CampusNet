import { useEffect } from 'react';
import { useNavigate } from 'react-router-dom';
import Ic from '../components/Ic';
import { useI18n } from '../i18n';
import { tokenStore } from '../api/client';
import heroImg from '../images/bggg.webp';
import BrandMark from '../components/BrandMark';
import { useUniversity } from '../university';

export const SEEN_KEY = "cc_seen";
export const markSeen = () => { try { localStorage.setItem(SEEN_KEY, "1"); } catch { /* private mode */ } };

/** Dedicated University Welcome Screen (replicates ATBU experience cleanly for ATBU, FUHSA & SAZU). */
export default function LandingPage({ onLogin, onRegister }) {
  const { t } = useI18n();
  const { uni } = useUniversity();
  const navigate = useNavigate();

  useEffect(() => { if (tokenStore.isLoggedIn()) navigate("/", { replace: true }); }, [navigate]);

  const guest = () => { markSeen(); navigate("/", { replace: true }); };

  return (
    <main className="lp">
      <img className="lp-bg" src={heroImg} alt="" aria-hidden="true" />
      <div className="lp-card">
        <div className="lp-photo">
          <img className="lp-img" src={heroImg} alt="" fetchpriority="high" />
          <div className="lp-brand">
            <span className="lp-logo"><BrandMark size={78} bare /></span>
            <span className="lp-name">Campus<b>Network</b></span>
          </div>
        </div>
        <div className="lp-body">
          <div style={{ display: "inline-flex", alignItems: "center", justifyContent: "center", gap: 6, margin: "0 auto", padding: "6px 14px", borderRadius: 999, background: "var(--surfH)", border: "1px solid var(--brd)", fontSize: 12, fontWeight: 800, color: "var(--txt)", flexWrap: "wrap" }}>
            <Ic n="cap" s={13} c="var(--accent)" />
            <span>{uni.name}</span>
          </div>
          <h1>{t("landing.title")}</h1>
          <p>{uni.tagline}</p>
          <div className="lp-actions">
            <button type="button" className="lp-btn lp-btn--pri" onClick={() => { markSeen(); onLogin(); }}>{t("nav.login")}</button>
            <button type="button" className="lp-btn lp-btn--sec" onClick={() => { markSeen(); onRegister(); }}>{t("nav.signup")}</button>
            <button type="button" className="lp-btn lp-btn--link" onClick={guest}>{t("landing.guest")} <Ic n="arrow" s={14} /></button>
            <button
              type="button"
              onClick={() => navigate("/choose-university")}
              style={{ fontSize: 12.5, fontWeight: 700, color: "var(--mut)", padding: "6px 0", textDecoration: "underline" }}
            >
              Switch University ({uni.shortName})
            </button>
          </div>
        </div>
      </div>
    </main>
  );
}
