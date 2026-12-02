"""Service helpers for official CampusNetwork community bootstrapping and notifications."""

from django.contrib.auth import get_user_model
from django.db import IntegrityError

from departments.tenancy import DEFAULT_UNIVERSITY, UNIVERSITY_MAP, normalize_university
from .models import Community, CommunityMembership

User = get_user_model()

OFFICIAL_SLUG = "campusnetwork"


def ensure_official_community(university: str = DEFAULT_UNIVERSITY):
    """Ensure the official CampusNetwork community exists for the requested university.
    Preserves `slug="campusnetwork"` unchanged for ATBU, and creates dedicated official
    communities for FUHSA and SAZU."""
    uni = normalize_university(university)
    meta = UNIVERSITY_MAP[uni]
    slug = meta["official_community_slug"]
    short = meta["short_name"]
    admin = (
        User.objects.filter(email__iexact="rookiepondeck@gmail.com").first()
        or User.objects.filter(is_superuser=True).order_by("id").first()
        or User.objects.filter(role="admin").order_by("id").first()
        or User.objects.filter(is_staff=True).order_by("id").first()
    )
    comm, created = Community.objects.get_or_create(
        slug=slug,
        defaults={
            "university": uni,
            "name": meta["official_community_name"],
            "description": (
                f"The official CampusNetwork (Cenet) community for announcements, platform updates, "
                f"campus-wide notices, and {short} student news."
            ),
            "category": Community.Category.CAMPUS_LIFE,
            "accent_color": meta["accent_color"],
            "visibility": Community.Visibility.PUBLIC,
            "rules": (
                f"1. Stay respectful and constructive.\n"
                f"2. Official updates are published by CampusNetwork administrators.\n"
                f"3. Keep discussions relevant to {short} students and campus life."
            ),
            "is_official": True,
            "creator": admin,
        },
    )
    if comm.university != uni:
        comm.university = uni
        comm.save(update_fields=["university"])
    if admin:
        if comm.creator_id is None:
            comm.creator = admin
            comm.save(update_fields=["creator"])
        CommunityMembership.objects.update_or_create(
            community=comm,
            user=admin,
            defaults={"role": CommunityMembership.Role.OWNER},
        )
    return comm


def auto_follow_official_community(user):
    """Automatically make a user follow their university's official CampusNetwork community."""
    if not user or not user.pk:
        return None
    uni = normalize_university(getattr(user, "university", DEFAULT_UNIVERSITY))
    comm = ensure_official_community(uni)
    role = (
        CommunityMembership.Role.OWNER
        if (user.is_superuser or getattr(user, "role", None) == "admin")
        else CommunityMembership.Role.FOLLOWER
    )
    try:
        membership, _ = CommunityMembership.objects.get_or_create(
            community=comm,
            user=user,
            defaults={"role": role, "notif_level": CommunityMembership.NotifLevel.ALL},
        )
        return membership
    except IntegrityError:
        return CommunityMembership.objects.filter(community=comm, user=user).first()
