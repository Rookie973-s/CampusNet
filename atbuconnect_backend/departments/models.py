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
