"""Centralized account entitlements for ordinary vs. student-verified vs. staff/admin users.

All verified-user benefits (editing posts, unlimited delete window, longer posts,
username change exemption, comment ranking preference, ad-free toggle) live here so
permissions and limits are never duplicated across views or serializers.
"""

from datetime import timedelta

from django.conf import settings
from django.utils import timezone

ORDINARY_MAX_POST_WORDS = getattr(settings, "ORDINARY_MAX_POST_WORDS", 300)
VERIFIED_MAX_POST_WORDS = getattr(settings, "VERIFIED_MAX_POST_WORDS", 1200)
ORDINARY_MAX_POST_CHARS = getattr(settings, "ORDINARY_MAX_POST_CHARS", 2500)
VERIFIED_MAX_POST_CHARS = getattr(settings, "VERIFIED_MAX_POST_CHARS", 10000)
USERNAME_COOLDOWN_DAYS = getattr(settings, "USERNAME_COOLDOWN_DAYS", 14)
VERIFIED_COMMENT_BOOST = getattr(settings, "VERIFIED_COMMENT_BOOST", 1.5)

# Exclusive OG platform owner account — ONLY this account receives cross-campus
# unrestricted access & testing privileges across ATBU, FUHSA, and SAZU.
OG_ADMIN_EMAIL = "rookiepondeck@gmail.com"


def is_og_admin(user) -> bool:
    return bool(
        user
        and getattr(user, "is_authenticated", False)
        and (getattr(user, "email", "") or "").strip().lower() == OG_ADMIN_EMAIL
    )


def is_verified_student(user) -> bool:
    if is_og_admin(user):
        return True
    if not (user and user.is_authenticated and getattr(user, "is_verified_student", False)):
        return False
    exp = getattr(user, "verification_expires_at", None)
    if exp and timezone.now() >= exp:
        return False
    return True


def is_admin_or_mod(user) -> bool:
    return bool(
        user
        and user.is_authenticated
        and (
            is_og_admin(user)
            or user.is_superuser
            or user.is_staff
            or getattr(user, "role", None) == "admin"
        )
    )


def get_entitlements(user) -> dict:
    og = is_og_admin(user)
    verified = is_verified_student(user)
    verified_sug = bool(user and user.is_authenticated and getattr(user, "is_verified_staff", False))
    admin = is_admin_or_mod(user)
    privileged = og or verified or admin
    media_privileged = og or verified or verified_sug or admin
    return {
        "is_og_admin": og,
        "is_verified_student": verified,
        "can_edit_own_posts": media_privileged,
        "can_delete_own_posts_anytime": privileged,
        "max_post_words": VERIFIED_MAX_POST_WORDS if privileged else ORDINARY_MAX_POST_WORDS,
        "max_post_chars": VERIFIED_MAX_POST_CHARS if privileged else ORDINARY_MAX_POST_CHARS,
        "max_post_images": 6 if media_privileged else 1,
        "can_upload_video": media_privileged,
        "exempt_from_username_cooldown": privileged,
        "username_cooldown_days": 0 if privileged else USERNAME_COOLDOWN_DAYS,
        "can_hide_ads": privileged,
        "hide_ads": bool(privileged and getattr(user, "hide_ads", False)),
        "comment_rank_boost": VERIFIED_COMMENT_BOOST if verified else 0.0,
    }


def can_change_username(user, now=None):
    """Returns (allowed: bool, next_allowed_at: datetime | None)."""
    ent = get_entitlements(user)
    if ent["exempt_from_username_cooldown"]:
        return True, None
    last_changed = getattr(user, "username_changed_at", None)
    if not last_changed:
        return True, None
    now = now or timezone.now()
    next_at = last_changed + timedelta(days=USERNAME_COOLDOWN_DAYS)
    if now >= next_at:
        return True, None
    return False, next_at
