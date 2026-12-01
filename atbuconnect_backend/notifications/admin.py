from django.contrib import admin

from departments.admin_tenancy import CampusScopedAdminMixin

from .models import Notification


@admin.register(Notification)
class NotificationAdmin(CampusScopedAdminMixin, admin.ModelAdmin):
    campus_lookup = "user__university"
    list_display = ["user", "type", "text", "read", "created_at"]
    list_filter = ["user__university", "type", "read"]
