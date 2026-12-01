import { createContext, createElement, useContext, useState, useEffect, useCallback } from "react";

export const UNI_STORAGE_KEY = "cn_university";
export const UNI_CHOSEN_KEY = "cn_university_chosen";

export const UNIVERSITIES = {
  atbu: {
    code: "atbu",
    shortName: "ATBU",
    name: "Abubakar Tafawa Balewa University",
    location: "Bauchi, Bauchi State",
    tagline: "Discover campus conversations, explore academic PDF resources, and stay connected with ATBU Bauchi.",
    heroSub: "Ask questions, access verified course PDFs, join campus communities, and connect directly with ATBU SUG representatives.",
    footerLabel: "ATBU Student Community",
    primary: "#0A1730",
    primaryDark: "#000B18",
    accent: "#2563EB",
    accentLight: "#60A5FA",
    chipBg: "rgba(37, 99, 235, 0.14)",
    gradient: "linear-gradient(135deg, #000B18 0%, #0A1730 52%, #2563EB 100%)",
    pillGrad: "linear-gradient(180deg, #5294FF 0%, #2563EB 55%, #1D4ED8 100%)",
    badgeLabel: "Bauchi · Federal University of Technology",
  },
  fuhsa: {
    code: "fuhsa",
    shortName: "FUHSA",
    name: "Federal University of Health Sciences, Azare",
    location: "Azare, Bauchi State",
    tagline: "Discover campus conversations, share medical & health sciences resources, and stay connected with FUHSA Azare.",
    heroSub: "Ask questions, access verified health sciences PDFs, join student communities, and connect directly with FUHSA SUG representatives.",
    footerLabel: "FUHSA Azare Student Community",
    primary: "#4A040E",
    primaryDark: "#2A0208",
    accent: "#9F1239",
    accentLight: "#FB7185",
    chipBg: "rgba(159, 18, 57, 0.14)",
    gradient: "linear-gradient(135deg, #2A0208 0%, #580A18 52%, #9F1239 100%)",
    pillGrad: "linear-gradient(180deg, #BE123C 0%, #9F1239 55%, #881337 100%)",
    badgeLabel: "Azare · Health Sciences Excellence",
  },
  sazu: {
    code: "sazu",
    shortName: "SAZU",
    name: "Sa'adu Zungur University",
    location: "Gadau, Bauchi State",
    tagline: "Discover campus conversations, explore academic PDF resources, and stay connected with Sa'adu Zungur University.",
    heroSub: "Ask questions, access verified faculty PDFs, join campus communities, and connect directly with SAZU SUG representatives.",
    footerLabel: "SAZU Student Community",
    primary: "#064E3B",
    primaryDark: "#032E23",
    accent: "#059669",
    accentLight: "#34D399",
    gold: "#D97706",
    chipBg: "rgba(5, 150, 105, 0.14)",
    gradient: "linear-gradient(135deg, #032E23 0%, #064E3B 52%, #059669 100%)",
    pillGrad: "linear-gradient(180deg, #10B981 0%, #059669 55%, #047857 100%)",
    badgeLabel: "Gadau · Bauchi State University",
  },
};

export const UNIVERSITY_LIST = [UNIVERSITIES.atbu, UNIVERSITIES.fuhsa, UNIVERSITIES.sazu];

export function normalizeUniCode(raw) {
  const v = String(raw || "").trim().toLowerCase();
  return UNIVERSITIES[v] ? v : "atbu";
}

export function getSelectedUniversity() {
  try {
    const saved = localStorage.getItem(UNI_STORAGE_KEY);
    if (saved && UNIVERSITIES[saved]) return saved;
  } catch { /* private mode */ }
  return "atbu";
}

export function hasChosenUniversity() {
  try {
    return localStorage.getItem(UNI_CHOSEN_KEY) === "1" && !!UNIVERSITIES[localStorage.getItem(UNI_STORAGE_KEY)];
  } catch {
    return false;
  }
}

export function persistUniversity(code, { markChosen = true } = {}) {
  const clean = normalizeUniCode(code);
  try {
    localStorage.setItem(UNI_STORAGE_KEY, clean);
    if (markChosen) localStorage.setItem(UNI_CHOSEN_KEY, "1");
  } catch { /* private mode */ }
  if (typeof document !== "undefined") {
    document.documentElement.dataset.uni = clean;
  }
  return clean;
}

const UniversityContext = createContext({
  uniCode: "atbu",
  uni: UNIVERSITIES.atbu,
  chosen: false,
  selectUniversity: () => {},
  universities: UNIVERSITY_LIST,
});

export function UniversityProvider({ children }) {
  const [uniCode, setUniCode] = useState(getSelectedUniversity);
  const [chosen, setChosen] = useState(hasChosenUniversity);

  useEffect(() => {
    document.documentElement.dataset.uni = uniCode;
  }, [uniCode]);

  const selectUniversity = useCallback((code, opts = { markChosen: true }) => {
    const clean = persistUniversity(code, opts);
    setUniCode(clean);
    if (opts.markChosen !== false) setChosen(true);
    return clean;
  }, []);

  return createElement(
    UniversityContext.Provider,
    {
      value: {
        uniCode,
        uni: UNIVERSITIES[uniCode] || UNIVERSITIES.atbu,
        chosen,
        selectUniversity,
        universities: UNIVERSITY_LIST,
      },
    },
    children
  );
}

export function useUniversity() {
  return useContext(UniversityContext);
}
