from django.contrib import admin

from departments.admin_tenancy import CampusScopedAdminMixin

from .models import Conversation, Message, SavedChatQuestion


@admin.register(Conversation)
class ConversationAdmin(CampusScopedAdminMixin, admin.ModelAdmin):
    campus_lookup = "student__university"
    list_display = ["id", "student", "sug_rep", "status", "updated_at"]
    list_filter = ["student__university", "status"]
    search_fields = ["student__username", "sug_rep__username"]


@admin.register(Message)
class MessageAdmin(CampusScopedAdminMixin, admin.ModelAdmin):
    campus_lookup = "conversation__student__university"
    list_display = ["id", "conversation", "sender", "is_read", "created_at"]
    list_filter = ["is_read"]


@admin.register(SavedChatQuestion)
class SavedChatQuestionAdmin(CampusScopedAdminMixin, admin.ModelAdmin):
    campus_lookup = "user__university"
    list_display = ["user", "message", "created_at"]
