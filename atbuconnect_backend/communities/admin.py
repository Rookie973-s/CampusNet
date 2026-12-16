from django.contrib import admin

from departments.admin_tenancy import CampusScopedAdminMixin

from .models import (
    Community, CommunityMembership, CommunityPost, CommunityPostBookmark,
    CommunityPostComment, CommunityPostReport, CommunityPostRepost,
)


@admin.register(Community)
class CommunityAdmin(CampusScopedAdminMixin, admin.ModelAdmin):
    campus_lookup = "university"
    list_display = ["name", "university", "slug", "category", "visibility", "is_official", "creator", "created_at"]
    list_filter = ["university", "category", "visibility", "is_official"]
    search_fields = ["name", "slug", "description"]
    prepopulated_fields = {"slug": ("name",)}


@admin.register(CommunityMembership)
class CommunityMembershipAdmin(CampusScopedAdminMixin, admin.ModelAdmin):
    campus_lookup = "community__university"
    list_display = ["community", "user", "role", "notif_level", "joined_at"]
    list_filter = ["role", "notif_level"]
    search_fields = ["community__name", "user__username"]


@admin.register(CommunityPost)
class CommunityPostAdmin(CampusScopedAdminMixin, admin.ModelAdmin):
    campus_lookup = "community__university"
    list_display = ["community", "author", "title", "is_important", "created_at"]
    list_filter = ["is_important", "community"]
    search_fields = ["title", "body"]


@admin.register(CommunityPostComment)
class CommunityPostCommentAdmin(CampusScopedAdminMixin, admin.ModelAdmin):
    campus_lookup = "post__community__university"
    list_display = ["post", "author", "created_at"]


@admin.register(CommunityPostReport)
class CommunityPostReportAdmin(CampusScopedAdminMixin, admin.ModelAdmin):
    campus_lookup = "post__community__university"
    list_display = ["post", "reporter", "reason", "resolved", "created_at"]
    list_filter = ["resolved"]


@admin.register(CommunityPostRepost)
class CommunityPostRepostAdmin(CampusScopedAdminMixin, admin.ModelAdmin):
    campus_lookup = "post__community__university"
    list_display = ["post", "user", "created_at"]
    search_fields = ["post__title", "user__username"]


@admin.register(CommunityPostBookmark)
class CommunityPostBookmarkAdmin(CampusScopedAdminMixin, admin.ModelAdmin):
    campus_lookup = "post__community__university"
    list_display = ["post", "user", "created_at"]
