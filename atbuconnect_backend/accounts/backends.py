"""Campus-aware authentication backend supporting per-university usernames & globally unique emails."""

from django.contrib.auth import get_user_model
from django.contrib.auth.backends import ModelBackend

from departments.tenancy import get_request_university

User = get_user_model()


class CampusAuthBackend(ModelBackend):
    """Authenticates by globally unique email/phone OR university-scoped username.

    Because usernames are unique per university (`unique_username_per_university`),
    two students at ATBU and FUHSA can share the same username while emails remain
    globally unique across the platform.
    """

    def authenticate(self, request, username=None, password=None, **kwargs):
        if not username or password is None:
            return None

        identifier = str(username).strip()
        candidates = []

        # 1. Globally unique email match (works seamlessly in Django Admin & across campuses)
        by_email = User.objects.filter(email__iexact=identifier).first()
        if by_email:
            candidates.append(by_email)

        # 2. If request is for Django Admin, prefer staff/superusers matching username
        is_admin_req = bool(request and str(getattr(request, "path", "")).startswith("/admin"))
        if is_admin_req:
            for u in User.objects.filter(username__iexact=identifier, is_staff=True):
                if u not in candidates:
                    candidates.append(u)

        # 3. Active university username match
        if request is not None:
            uni = get_request_university(request)
            by_uni = User.objects.filter(university=uni, username__iexact=identifier).first()
            if by_uni and by_uni not in candidates:
                candidates.append(by_uni)

        # 4. Fallback: any remaining user with that username (handles single-campus tests or admin)
        for u in User.objects.filter(username__iexact=identifier)[:5]:
            if u not in candidates:
                candidates.append(u)

        for user in candidates:
            if user.check_password(password) and self.user_can_authenticate(user):
                return user

        # Mitigate timing attacks when no candidate matched
        User().set_password(password)
        return None
