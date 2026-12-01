from rest_framework import generics, permissions

from .models import Department, University
from .serializers import DepartmentSerializer, UniversitySerializer
from .tenancy import UNIVERSITY_CATALOG, get_request_university


def ensure_university_catalog_seeded(only_code: str | None = None):
    """Idempotently ensure ATBU, FUHSA & SAZU universities and FUHSA/SAZU faculties exist.
    Never modifies or deletes existing ATBU faculty records."""
    from library.models import AcademicDepartment

    for idx, entry in enumerate(UNIVERSITY_CATALOG, start=1):
        code = entry["code"]
        University.objects.get_or_create(
            code=code,
            defaults={
                "short_name": entry["short_name"],
                "name": entry["name"],
                "location": entry["location"],
                "tagline": entry["tagline"],
                "primary_color": entry["primary_color"],
                "accent_color": entry["accent_color"],
                "secondary_color": entry["secondary_color"],
                "order": idx,
            },
        )
        if only_code and code != only_code:
            continue
        # Only seed faculties for FUHSA/SAZU automatically (or ATBU if completely empty)
        if code == "atbu" and Department.objects.filter(university="atbu").exists():
            continue
        if Department.objects.filter(university=code).exists():
            continue
        for f_idx, (fac_name, color, sub_depts) in enumerate(entry["faculties"], start=1):
            fac, _ = Department.objects.get_or_create(
                university=code,
                name=fac_name,
                defaults={"color": color, "order": f_idx},
            )
            for sd in sub_depts:
                AcademicDepartment.objects.get_or_create(faculty=fac, name=sd)


class UniversityListView(generics.ListAPIView):
    """GET /api/universities/ — public list of supported universities (ATBU, FUHSA, SAZU)."""

    serializer_class = UniversitySerializer
    permission_classes = [permissions.AllowAny]
    pagination_class = None

    def get_queryset(self):
        ensure_university_catalog_seeded()
        return University.objects.filter(is_active=True)


class DepartmentListView(generics.ListAPIView):
    """GET /api/departments/ — returns faculties strictly for the active university."""

    serializer_class = DepartmentSerializer
    permission_classes = [permissions.AllowAny]
    pagination_class = None

    def get_queryset(self):
        uni = get_request_university(self.request)
        if not Department.objects.filter(university=uni).exists():
            ensure_university_catalog_seeded(only_code=uni)
        return Department.objects.filter(university=uni).prefetch_related("academic_departments")
