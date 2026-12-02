from django.db import models

from .tenancy import DEFAULT_UNIVERSITY, UNIVERSITY_CHOICES


class University(models.Model):
    """Supported universities on CampusNetwork (CNET): ATBU, FUHSA, SAZU."""

    code = models.CharField(max_length=16, unique=True, db_index=True)
    short_name = models.CharField(max_length=24)
    name = models.CharField(max_length=160)
    location = models.CharField(max_length=120, blank=True)
    tagline = models.CharField(max_length=240, blank=True)
    primary_color = models.CharField(max_length=7, default="#0A1730")
    accent_color = models.CharField(max_length=7, default="#2563EB")
    secondary_color = models.CharField(max_length=7, default="#60A5FA")
    is_active = models.BooleanField(default=True)
    order = models.PositiveSmallIntegerField(default=0)

    class Meta:
        ordering = ["order", "name"]
        verbose_name_plural = "Universities"

    def __str__(self):
        return f"{self.short_name} — {self.name}"


class Department(models.Model):
    """Academic Faculty scoped to a specific university (ATBU, FUHSA, or SAZU)."""

    university = models.CharField(
        max_length=16, choices=UNIVERSITY_CHOICES, default=DEFAULT_UNIVERSITY, db_index=True
    )
    name = models.CharField(max_length=120)
    color = models.CharField(max_length=7, default="#3B82F6")
    order = models.PositiveSmallIntegerField(default=0)

    class Meta:
        ordering = ["university", "order", "name"]
        verbose_name = "Academic Faculty"
        verbose_name_plural = "Academic Faculties"
        constraints = [
            models.UniqueConstraint(fields=["university", "name"], name="unique_faculty_per_university")
        ]

    def __str__(self):
        return f"{self.name} ({self.university.upper()})"

    @property
    def count(self):
        """Number of questions asked in this department — matches the
        `d.count` badge used throughout the frontend."""
        return self.questions.filter(university=self.university).count()


class AppRelease(models.Model):
    """Admin-managed Android APK release metadata for in-app update prompts & website download banner."""

    platform = models.CharField(max_length=16, default="android", unique=True)
    latest_version = models.CharField(max_length=32, default="2.0.0", help_text="e.g. 2.1.0")
    latest_build = models.PositiveIntegerField(default=2, help_text="Must match pubspec.yaml +N build number")
    min_supported_build = models.PositiveIntegerField(default=1, help_text="Builds below this force an update")
    apk_url = models.URLField(
        max_length=500,
        blank=True,
        default="",
        help_text="Direct HTTPS download link to your campusnetwork.apk (e.g. GitHub Releases or Google Drive).",
    )
    release_notes = models.TextField(
        blank=True,
        default="Bug fixes, multi-university support (ATBU, FUHSA, SAZU), and performance improvements.",
    )
    is_active = models.BooleanField(default=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        verbose_name = "App Release (APK Auto-Update)"
        verbose_name_plural = "App Releases (APK Auto-Update)"

    def __str__(self):
        return f"{self.platform.upper()} v{self.latest_version} (build {self.latest_build})"
