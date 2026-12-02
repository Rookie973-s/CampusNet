from django.conf import settings
from rest_framework import generics, permissions
from rest_framework.decorators import api_view, permission_classes
from rest_framework.response import Response

from .models import AppRelease, Department, University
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


@api_view(["GET"])
@permission_classes([permissions.AllowAny])
def app_version_view(request):
    """GET /api/app-version/ — returns latest Android APK version & download link."""
    rel = AppRelease.objects.filter(platform__iexact="android", is_active=True).order_by("-updated_at").first()
    if rel is not None:
        resp = Response({
            "platform": rel.platform,
            "latest_version": rel.latest_version,
            "latest_build": rel.latest_build,
            "min_supported_build": rel.min_supported_build,
            "apk_url": rel.apk_url,
            "release_notes": rel.release_notes,
            "updated_at": rel.updated_at.isoformat(),
        })
    else:
        resp = Response({
            "platform": "android",
            "latest_version": getattr(settings, "ANDROID_APP_VERSION", "2.0.0"),
            "latest_build": int(getattr(settings, "ANDROID_APP_BUILD", 2)),
            "min_supported_build": 1,
            "apk_url": getattr(settings, "ANDROID_APK_URL", ""),
            "release_notes": "Multi-university support (ATBU, FUHSA, SAZU) and performance upgrades.",
            "updated_at": None,
        })
    resp["Cache-Control"] = "no-cache, max-age=0"
    return resp
