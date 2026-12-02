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
    primary: "#3E3239",
    primaryDark: "#2A2126",
    accent: "#6B5560",
    accentLight: "#C7A9A3",
    softTint: "#E8D2C4",
    chipBg: "rgba(107, 85, 96, 0.14)",
    gradient: "linear-gradient(135deg, #3E3239 0%, #6B5560 55%, #9E8189 100%)",
    pillGrad: "linear-gradient(180deg, #9E8189 0%, #6B5560 55%, #3E3239 100%)",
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
    primary: "#051F20",
    primaryDark: "#051F20",
    accent: "#235347",
    accentLight: "#8EB69B",
    softTint: "#DAF1DE",
    chipBg: "rgba(35, 83, 71, 0.14)",
    gradient: "linear-gradient(135deg, #051F20 0%, #0B2B26 42%, #163832 72%, #235347 100%)",
    pillGrad: "linear-gradient(180deg, #235347 0%, #163832 55%, #0B2B26 100%)",
    badgeLabel: "Gadau · Bauchi State University",
  },
};

export const UNIVERSITY_LIST = [UNIVERSITIES.atbu, UNIVERSITIES.fuhsa, UNIVERSITIES.sazu];

export function normalizeUniCode(raw) {
  const v = String(raw || "").trim().toLowerCase();
  return UNIVERSITIES[v] ? v : "atbu";
}

export function getLevelsForUniversity(raw) {
  const code = normalizeUniCode(raw);
  if (code === "fuhsa" || code === "sazu") return ["100", "200", "300", "400"];
  return ["100", "200", "300", "400", "500"];
}

export function getLevelLabelsForUniversity(raw, { includePostgrad = false } = {}) {
  const base = getLevelsForUniversity(raw).map((l) => `${l} Level`);
  return includePostgrad ? [...base, "Postgraduate"] : base;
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
