import { Link } from "react-router-dom";
import Ic from "../Ic";
import BrandMark from "../BrandMark";
import { useLiveApkUrl } from "../AndroidAppPrompt";
import { useUniversity } from "../../university";

export default function Footer() {
  const { uni } = useUniversity();
  const apkUrl = useLiveApkUrl();
  return (
    <footer className="site-footer" role="contentinfo">
      <div className="site-footer-inner">
        <div className="site-footer-brand">
          <BrandMark size={24} />
          <div className="site-footer-brand-txt">
            <strong>CampusNetwork</strong>
            <span>(Cenet) · {uni.footerLabel}</span>
          </div>
        </div>
        <nav className="site-footer-links" aria-label="Footer">
          <Link to="/campus/atbu">ATBU</Link>
          <Link to="/campus/fuhsa">FUHSA</Link>
          <Link to="/campus/sazu">SAZU</Link>
          <Link to="/about">About</Link>
          <Link to="/communities">Communities</Link>
          <Link to="/apply">SUG Access</Link>
          <a href={apkUrl} target="_blank" rel="noopener noreferrer" className="site-footer-mail">
            <Ic n="download" s={13} /> Android App (APK)
          </a>
          <a href="mailto:campusnetworkcenet@gmail.com" className="site-footer-mail">
            <Ic n="mail" s={13} /> campusnetworkcenet@gmail.com
          </a>
        </nav>
        <div className="site-footer-copy">
          © {new Date().getFullYear()} CampusNetwork (Cenet)
        </div>
      </div>
    </footer>
  );
}
