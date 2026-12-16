from django.contrib import admin, messages
from django.http import HttpResponse
from django.urls import path, reverse
from django.utils.html import format_html

from config.email_templates import render_branded_email
from config.security import send_platform_email
from departments.admin_tenancy import CampusScopedAdminMixin

from .models import EmailBroadcast, Notification, PromoPushLog, PushBroadcast, PushToken
from .services import make_unsubscribe_url, send_email_broadcast, send_push_broadcast, trigger_trending_question_push


@admin.register(Notification)
class NotificationAdmin(CampusScopedAdminMixin, admin.ModelAdmin):
    campus_lookup = "user__university"
    list_display = ["user", "type", "text", "read", "created_at"]
    list_filter = ["user__university", "type", "read"]


@admin.register(PushToken)
class PushTokenAdmin(CampusScopedAdminMixin, admin.ModelAdmin):
    campus_lookup = "user__university"
    list_display = ["user", "platform", "updated_at"]
    list_filter = ["platform"]


@admin.register(EmailBroadcast)
class EmailBroadcastAdmin(admin.ModelAdmin):
    list_display = [
        "subject", "audience", "university", "status", "sent_count",
        "failed_count", "preview_link", "created_at", "sent_at",
    ]
    list_filter = ["status", "audience", "university"]
    search_fields = ["subject", "heading", "body"]
    readonly_fields = ["status", "sent_count", "failed_count", "last_error", "created_by", "created_at", "sent_at", "preview_link"]
    actions = ["action_send_test_to_me", "action_send_broadcast"]

    def save_model(self, request, obj, form, change):
        if not obj.created_by_id:
            obj.created_by = request.user
        super().save_model(request, obj, form, change)

    def get_urls(self):
        urls = super().get_urls()
        custom = [
            path(
                "<int:pk>/preview/",
                self.admin_site.admin_view(self.preview_view),
                name="notifications_emailbroadcast_preview",
            ),
        ]
        return custom + urls

    def preview_link(self, obj):
        if not obj or not obj.pk:
            return "Save to preview"
        url = reverse("admin:notifications_emailbroadcast_preview", args=[obj.pk])
        return format_html('<a class="button" href="{}" target="_blank">Preview HTML</a>', url)

    preview_link.short_description = "Email Preview"

    def preview_view(self, request, pk):
        bc = self.get_object(request, pk)
        if not bc:
            return HttpResponse("Broadcast not found", status=404)
        html = render_branded_email(
            subject=bc.subject,
            message=bc.body,
            headline=bc.heading,
            preheader=bc.preheader,
            cta_label=bc.cta_label,
            cta_url=bc.cta_url,
            image_url=bc.image_url,
            unsubscribe_url="https://api.campusnetwork.com.ng/api/auth/unsubscribe/?token=PREVIEW",
            is_marketing=True,
        )
        return HttpResponse(html, content_type="text/html; charset=utf-8")

    @admin.action(description="Send TEST email to my admin email")
    def action_send_test_to_me(self, request, queryset):
        if not request.user.email:
            self.message_user(request, "Your admin account has no email address.", level=messages.ERROR)
            return
        for bc in queryset[:3]:
            ok = send_platform_email(
                recipient_email=request.user.email,
                subject=f"[TEST] {bc.subject}",
                message=bc.body,
                allow_formsubmit=False,
                headline=bc.heading,
                preheader=bc.preheader,
                cta_label=bc.cta_label,
                cta_url=bc.cta_url,
                image_url=bc.image_url,
                unsubscribe_url=make_unsubscribe_url(request.user),
                is_marketing=True,
            )
            if ok:
                self.message_user(request, f"Test email sent to {request.user.email} for '{bc.subject}'.", level=messages.SUCCESS)
            else:
                self.message_user(request, f"Could not deliver test email for '{bc.subject}'. Check BREVO_API_KEY.", level=messages.WARNING)

    @admin.action(description="Send Email Broadcast to selected audience (background)")
    def action_send_broadcast(self, request, queryset):
        count = 0
        for bc in queryset:
            if bc.status == EmailBroadcast.Status.SENDING:
                continue
            send_email_broadcast(bc, async_run=True)
            count += 1
        self.message_user(
            request,
            f"Queued {count} email broadcast(s) via Brevo. Refresh in a moment to view sent/failed counts.",
            level=messages.SUCCESS,
        )


@admin.register(PushBroadcast)
class PushBroadcastAdmin(admin.ModelAdmin):
    list_display = [
        "title", "audience", "university", "deep_link", "is_promotional",
        "status", "sent_count", "skipped_count", "created_at", "sent_at",
    ]
    list_filter = ["status", "audience", "university", "is_promotional"]
    readonly_fields = ["status", "sent_count", "skipped_count", "failed_count", "created_by", "created_at", "sent_at"]
    actions = ["action_send_push", "action_trigger_trending_push"]

    def save_model(self, request, obj, form, change):
        if not obj.created_by_id:
            obj.created_by = request.user
        super().save_model(request, obj, form, change)

    @admin.action(description="Send Push Broadcast (respects 1/day cap & Africa/Lagos quiet hours)")
    def action_send_push(self, request, queryset):
        for bc in queryset:
            res = send_push_broadcast(bc)
            if res.get("deferred"):
                self.message_user(request, f"'{bc.title}' deferred: {res['reason']}.", level=messages.WARNING)
            else:
                self.message_user(
                    request,
                    f"'{bc.title}' sent to {res['sent']} user(s) ({res['skipped']} skipped by cap/opt-out).",
                    level=messages.SUCCESS,
                )

    @admin.action(description="Send Automated 'Trending Question Needs Your Answer' Push")
    def action_trigger_trending_push(self, request, queryset):
        res = trigger_trending_question_push()
        if not res:
            self.message_user(request, "No recent questions found to promote.", level=messages.WARNING)
        elif res.get("deferred"):
            self.message_user(request, f"Deferred: {res['reason']}.", level=messages.WARNING)
        else:
            self.message_user(request, f"Trending push sent to {res['sent']} user(s).", level=messages.SUCCESS)


@admin.register(PromoPushLog)
class PromoPushLogAdmin(admin.ModelAdmin):
    list_display = ["user", "broadcast", "sent_at"]
    readonly_fields = ["user", "broadcast", "sent_at"]
