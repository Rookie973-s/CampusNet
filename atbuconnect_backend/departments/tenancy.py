"""Multi-university tenancy helpers and official university catalog for CampusNetwork (CNET).

Supports:
- ATBU  : Abubakar Tafawa Balewa University (Bauchi) — Navy Blue & Light Blue (preserved unchanged)
- FUHSA : Federal University of Health Sciences, Azare — Oxblood / Dark Red & Warm Rose
- SAZU  : Sa'adu Zungur University (Bauchi State) — Deep Royal Emerald & Warm Gold
"""

from __future__ import annotations

DEFAULT_UNIVERSITY = "atbu"

UNIVERSITY_CHOICES = [
    ("atbu", "Abubakar Tafawa Balewa University (ATBU)"),
    ("fuhsa", "Federal University of Health Sciences, Azare (FUHSA)"),
    ("sazu", "Sa'adu Zungur University (SAZU)"),
]

VALID_UNIVERSITIES = {code for code, _ in UNIVERSITY_CHOICES}

UNIVERSITY_CATALOG = [
    {
        "code": "atbu",
        "short_name": "ATBU",
        "name": "Abubakar Tafawa Balewa University",
        "location": "Bauchi, Bauchi State",
        "tagline": "Your Campus. Your Community. Your Connection at ATBU Bauchi.",
        "primary_color": "#0A1730",
        "accent_color": "#2563EB",
        "secondary_color": "#60A5FA",
        "official_community_slug": "campusnetwork",
        "official_community_name": "CampusNetwork",
        "faculties": [
            # Existing ATBU faculties are preserved as-is; listed here only for fallback seeding on empty DBs
            ("Sciences", "#F97316", ["Biochemistry", "Biological Sciences", "Chemistry", "Geology", "Mathematical Sciences", "Microbiology", "Physics"]),
            ("Engineering", "#10B981", ["Agricultural & Bioresource Engineering", "Automobile Engineering", "Chemical Engineering", "Civil Engineering", "Computer & Communications Engineering", "Electrical & Electronics Engineering", "Mechanical Engineering", "Mechatronics & Systems Engineering", "Petroleum Engineering"]),
            ("Computing", "#3B82F6", ["Computer Science", "Cyber Security", "Information Technology", "Software Engineering"]),
            ("Agriculture", "#22C55E", ["Agricultural Economics & Extension", "Animal Production", "Crop Production", "Soil Science"]),
            ("Environmental Technology", "#14B8A6", ["Architecture", "Building", "Environmental Management Technology", "Estate Management", "Industrial Design", "Quantity Surveying", "Surveying & Geoinformatics", "Urban & Regional Planning"]),
            ("Management Science", "#8B5CF6", ["Accounting", "Banking & Finance", "Business Management", "Entrepreneurship"]),
            ("Technology Education", "#EAB308", ["Educational Foundations", "Science Education", "Vocational & Technology Education"]),
            ("Medical Sciences", "#EF4444", ["Human Anatomy", "Human Physiology", "Medicine & Surgery", "Nursing Science"]),
            ("Veterinary Medicine", "#06B6D4", ["Veterinary Medicine"]),
        ],
    },
    {
        "code": "fuhsa",
        "short_name": "FUHSA",
        "name": "Federal University of Health Sciences, Azare",
        "location": "Azare, Bauchi State",
        "tagline": "Your Campus. Your Community. Your Connection at FUHSA Azare.",
        "primary_color": "#3E3239",
        "accent_color": "#6B5560",
        "secondary_color": "#9E8189",
        "official_community_slug": "campusnetwork-fuhsa",
        "official_community_name": "CampusNetwork FUHSA",
        "faculties": [
            ("Faculty of Allied Health Sciences", "#6B5560", ["Audiology", "Environmental Health Science", "Human Nutrition & Dietetics", "Information Technology & Health Informatics", "Nursing Science", "Optometry", "Physiotherapy", "Radiography"]),
            ("Faculty of Basic Clinical Sciences", "#3E3239", ["Chemical Pathology", "Haematology & Blood Transfusion", "Histopathology", "Medical Microbiology & Parasitology", "Pharmacology & Therapeutics"]),
            ("Faculty of Basic Medical Sciences", "#9E8189", ["Human Anatomy", "Human Physiology", "Medical Biochemistry"]),
            ("Faculty of Clinical Sciences", "#5A4550", ["Community Medicine", "Internal Medicine", "Medicine & Surgery (MBBS)", "Obstetrics & Gynaecology", "Paediatrics", "Surgery"]),
            ("Faculty of Dentistry", "#C7A9A3", ["Child Dental Health", "Dental Surgery (BDS)", "Oral & Maxillofacial Surgery", "Preventive Dentistry", "Restorative Dentistry"]),
            ("Faculty of Integrated Health Sciences", "#7D6270", ["Complementary & Integrated Health", "Health Information Management", "Public Health"]),
            ("Faculty of Science", "#4F3D47", ["Biochemistry", "Biology", "Chemistry", "Computer Science", "Mathematics", "Microbiology", "Physics"]),
        ],
    },
    {
        "code": "sazu",
        "short_name": "SAZU",
        "name": "Sa'adu Zungur University",
        "location": "Gadau, Bauchi State",
        "tagline": "Your Campus. Your Community. Your Connection at Sa'adu Zungur University.",
        "primary_color": "#051F20",
        "accent_color": "#163832",
        "secondary_color": "#8EB69B",
        "official_community_slug": "campusnetwork-sazu",
        "official_community_name": "CampusNetwork SAZU",
        "faculties": [
            ("Faculty of Agriculture", "#163832", ["Agricultural Economics & Extension", "Animal Science", "Crop Production", "Soil Science"]),
            ("Faculty of Arts", "#235347", ["Arabic", "English Language", "Hausa", "History", "Islamic Studies"]),
            ("Faculty of Basic Medical Sciences", "#0B2B26", ["Anatomy", "Human Physiology", "Medical Biochemistry", "Pharmacology", "Public Health"]),
            ("Faculty of Education", "#2E6A5B", ["Education & Biology", "Education & Chemistry", "Education & English", "Education & Mathematics", "Education & Physics", "Library & Information Science"]),
            ("Faculty of Law", "#051F20", ["Common & Islamic Law", "Private & Business Law", "Public Law"]),
            ("Faculty of Management Sciences", "#1B443B", ["Accounting", "Business Administration", "Public Administration"]),
            ("Faculty of Pharmaceutical Sciences", "#367A69", ["Clinical Pharmacy", "Pharmaceutics", "Pharmacognosy", "Pharmacology & Toxicology", "Pharmacy"]),
            ("Faculty of Science", "#235347", ["Biochemistry", "Botany", "Chemistry", "Computer Science", "Mathematical Sciences", "Microbiology", "Physics", "Zoology"]),
            ("Faculty of Social Sciences", "#163832", ["Economics", "Political Science", "Sociology"]),
        ],
    },
]

UNIVERSITY_MAP = {u["code"]: u for u in UNIVERSITY_CATALOG}


def normalize_university(raw, default: str = DEFAULT_UNIVERSITY) -> str:
    val = str(raw or "").strip().lower()
    return val if val in VALID_UNIVERSITIES else default


def get_levels_for_university(uni_code: str) -> list[int]:
    """ATBU has 100L–500L; FUHSA and SAZU currently run 100L–400L."""
    clean = normalize_university(uni_code)
    if clean in ("fuhsa", "sazu"):
        return [100, 200, 300, 400]
    return [100, 200, 300, 400, 500]


def get_request_university(request, *, allow_header_for_auth: bool = False) -> str:
    """Resolve the active university for a DRF/Django request with strict tenant security.

    - Authenticated non-superuser accounts are ALWAYS locked to `request.user.university`
      so users from one university cannot tamper with headers/query params to read or modify
      another university's data.
    - Superusers and the exclusive OG platform owner (`rookiepondeck@gmail.com`) may switch
      freely between ATBU, FUHSA, and SAZU via `?university=` or `X-University`.
    - Unauthenticated guests select their campus via `?university=` or `X-University` header
      (defaulting to `"atbu"` for 100% backward compatibility).
    """
    header_uni = ""
    query_uni = ""
    if request is not None:
        meta = getattr(request, "META", {}) or {}
        headers = getattr(request, "headers", {}) or {}
        header_uni = headers.get("X-University") or meta.get("HTTP_X_UNIVERSITY") or ""
        qp = getattr(request, "query_params", None) or getattr(request, "GET", {}) or {}
        query_uni = qp.get("university") or ""

    requested = normalize_university(query_uni or header_uni, default="")
    user = getattr(request, "user", None) if request is not None else None
    if user is not None and getattr(user, "is_authenticated", False):
        is_og = (getattr(user, "email", "") or "").strip().lower() == "rookiepondeck@gmail.com"
        if (getattr(user, "is_superuser", False) or is_og or allow_header_for_auth) and requested:
            return requested
        return normalize_university(getattr(user, "university", DEFAULT_UNIVERSITY))
    return requested or DEFAULT_UNIVERSITY
