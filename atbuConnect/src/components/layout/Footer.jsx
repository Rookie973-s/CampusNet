import { Link } from "react-router-dom";
import Ic from "../Ic";
import BrandMark from "../BrandMark";
import { useUniversity } from "../../university";

export default function Footer() {
  const { uni } = useUniversity();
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
          <Link to="/about">About</Link>
          <Link to="/communities">Communities</Link>
          <Link to="/apply">SUG Access</Link>
          <a href="mailto:support@campusnetwork.com.ng" className="site-footer-mail">
            <Ic n="mail" s={13} /> support@campusnetwork.com.ng
          </a>
        </nav>
        <div className="site-footer-copy">
          © {new Date().getFullYear()} CampusNetwork (Cenet)
        </div>
      </div>
    </footer>
  );
}
