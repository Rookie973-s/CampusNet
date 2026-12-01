"""Django Admin campus workspace switcher (ATBU / FUHSA / SAZU / All Campuses).

Lets administrators switch the entire Django Admin between ATBU, FUHSA, SAZU,
or All Campuses with one click — filtering every list view, FK dropdown, and
default university field cleanly without merging campus data in one view.
"""

from __future__ import annotations

from django.contrib.admin.views.decorators import staff_member_required
from django.shortcuts import redirect

from .tenancy import UNIVERSITY_CATALOG, VALID_UNIVERSITIES

ADMIN_CAMPUS_SESSION_KEY = "cnet_admin_campus"

ADMIN_CAMPUS_THEMES = {
    "all": {"label": "All Campuses", "bg": "#111827", "accent": "#3B82F6"},
    "atbu": {"label": "ATBU", "bg": "#0A1730", "accent": "#2563EB"},
    "fuhsa": {"label": "FUHSA", "bg": "#3E3239", "accent": "#9E8189"},
    "sazu": {"label": "SAZU", "bg": "#051F20", "accent": "#235347"},
}


def get_admin_campus(request) -> str | None:
    """Return 'atbu', 'fuhsa', 'sazu', or None when viewing All Campuses."""
    if request is None:
        return None
    val = (request.session.get(ADMIN_CAMPUS_SESSION_KEY) or "").strip().lower()
    return val if val in VALID_UNIVERSITIES else None


@staff_member_required
def switch_admin_campus_view(request, code: str):
    clean = (code or "").strip().lower()
    if clean in VALID_UNIVERSITIES:
        request.session[ADMIN_CAMPUS_SESSION_KEY] = clean
    else:
        request.session.pop(ADMIN_CAMPUS_SESSION_KEY, None)
    next_url = request.GET.get("next") or "/admin/"
    if not next_url.startswith("/admin"):
        next_url = "/admin/"
    return redirect(next_url)


def admin_campus_context(request):
    """Template context processor exposing the active campus switcher to Django Admin."""
    if not str(getattr(request, "path", "")).startswith("/admin"):
        return {}
    active = get_admin_campus(request) or "all"
    theme = ADMIN_CAMPUS_THEMES.get(active, ADMIN_CAMPUS_THEMES["all"])
    choices = [
        {"code": "all", "short_name": "All Campuses", "name": "All Universities", **ADMIN_CAMPUS_THEMES["all"]},
    ]
    for entry in UNIVERSITY_CATALOG:
        c = entry["code"]
        choices.append({
            "code": c,
            "short_name": entry["short_name"],
            "name": entry["name"],
            **ADMIN_CAMPUS_THEMES.get(c, ADMIN_CAMPUS_THEMES["all"]),
        })
    return {
        "admin_active_campus": active,
        "admin_campus_theme": theme,
        "admin_campus_choices": choices,
    }


class CampusScopedAdminMixin:
    """Mixin for Django ModelAdmins to automatically filter by the active Admin campus."""

    campus_lookup: str = "university"

    def get_queryset(self, request):
        qs = super().get_queryset(request)
        campus = get_admin_campus(request)
        if campus and self.campus_lookup:
            return qs.filter(**{self.campus_lookup: campus})
        return qs

    def get_changeform_initial_data(self, request):
        initial = super().get_changeform_initial_data(request)
        campus = get_admin_campus(request)
        if campus and any(f.name == "university" for f in self.model._meta.fields):
            initial.setdefault("university", campus)
        return initial

    def formfield_for_foreignkey(self, db_field, request, **kwargs):
        campus = get_admin_campus(request)
        if campus and db_field.related_model is not None:
            rel_fields = {f.name for f in db_field.related_model._meta.fields}
            if "university" in rel_fields:
                kwargs["queryset"] = db_field.related_model.objects.filter(university=campus)
            elif "faculty" in rel_fields:
                kwargs["queryset"] = db_field.related_model.objects.filter(faculty__university=campus)
            elif "academic_department" in rel_fields:
                kwargs["queryset"] = db_field.related_model.objects.filter(
                    academic_department__faculty__university=campus
                )
        return super().formfield_for_foreignkey(db_field, request, **kwargs)
