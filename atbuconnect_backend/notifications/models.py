from django.conf import settings
from django.db import models

User = settings.AUTH_USER_MODEL


class Notification(models.Model):
    class Type(models.TextChoices):
        ANSWER = "answer", "New answer"
        COMMENT = "comment", "New comment or reply"
        LIKE = "like", "Like or upvote"
        MENTION = "mention", "Mention"
        FOLLOW = "follow", "New follower"
        WELCOME = "welcome", "Welcome"
        POST_FROM_FOLLOWED = "followed_post", "New post from followed account"
        STAFF = "staff", "SUG / Staff application update"
        CLASS_REP = "class_rep", "Class representative status"
        VERIFICATION = "verification", "Student verification update"
        COMMUNITY = "community", "Community activity"
        CHAT = "chat", "SUG message"
        SYSTEM = "system", "System"

    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name="notifications")
    actor = models.ForeignKey(
        User, on_delete=models.SET_NULL, null=True, blank=True, related_name="triggered_notifications"
    )
    type = models.CharField(max_length=20, choices=Type.choices, default=Type.SYSTEM)
    text = models.CharField(max_length=255)
    link = models.CharField(max_length=255, blank=True)
    question = models.ForeignKey(
        "questions.Question", on_delete=models.SET_NULL, null=True, blank=True, related_name="+"
    )
    answer = models.ForeignKey(
        "questions.Answer", on_delete=models.SET_NULL, null=True, blank=True, related_name="+"
    )
    read = models.BooleanField(default=False)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ["-created_at"]

    def __str__(self):
        return f"{self.user}: {self.text[:40]}"


class PushToken(models.Model):
    """Stores Expo / FCM native mobile push tokens per user device."""

    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name="push_tokens")
    token = models.CharField(max_length=255, unique=True)
    platform = models.CharField(max_length=20, blank=True, default="android")
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ["-updated_at"]

    def __str__(self):
        return f"{self.user} ({self.platform}): {self.token[:24]}"


class EmailBroadcast(models.Model):
    """§15.2 Admin-composed engagement email broadcast sent via Brevo in background batches."""

    class Audience(models.TextChoices):
        ALL = "all", "All users"
        UNIVERSITY = "university", "Specific university"
        VERIFIED = "verified", "Verified students & SUG only"
        INACTIVE = "inactive", "Inactive for N days"

    class Status(models.TextChoices):
        DRAFT = "draft", "Draft"
        SCHEDULED = "scheduled", "Scheduled"
        SENDING = "sending", "Sending"
        SENT = "sent", "Sent"
        FAILED = "failed", "Failed"

    subject = models.CharField(max_length=180)
    preheader = models.CharField(max_length=180, blank=True, help_text="Short preview text shown in inbox list.")
    heading = models.CharField(max_length=200)
    body = models.TextField(help_text="Main message text (blank lines create paragraphs).")
    image_url = models.URLField(blank=True, help_text="Optional banner image URL (HTTPS).")
    cta_label = models.CharField(max_length=60, blank=True, default="Open Campus Network")
    cta_url = models.URLField(blank=True, default="https://campusnetwork.com.ng")

    audience = models.CharField(max_length=20, choices=Audience.choices, default=Audience.ALL)
    university = models.CharField(max_length=16, blank=True, help_text="Required when audience=university (atbu, fuhsa, sazu).")
    inactive_days = models.PositiveIntegerField(default=7, help_text="Used when audience=inactive.")
    scheduled_for = models.DateTimeField(null=True, blank=True)

    status = models.CharField(max_length=16, choices=Status.choices, default=Status.DRAFT)
    sent_count = models.PositiveIntegerField(default=0)
    failed_count = models.PositiveIntegerField(default=0)
    last_error = models.TextField(blank=True)
    created_by = models.ForeignKey(User, on_delete=models.SET_NULL, null=True, blank=True, related_name="+")
    created_at = models.DateTimeField(auto_now_add=True)
    sent_at = models.DateTimeField(null=True, blank=True)

    class Meta:
        ordering = ["-created_at"]

    def __str__(self):
        return f"[{self.status.upper()}] {self.subject}"


class PushBroadcast(models.Model):
    """§15.3 Admin-sent or automated engagement push (respects 1/day cap, quiet hours 22:00-07:00 WAT & opt-out)."""

    class Audience(models.TextChoices):
        ALL = "all", "All users"
        UNIVERSITY = "university", "Specific university"
        VERIFIED = "verified", "Verified students & SUG only"
        INACTIVE = "inactive", "Inactive for N days"

    class Status(models.TextChoices):
        DRAFT = "draft", "Draft"
        SENT = "sent", "Sent"
        DEFERRED_QUIET = "deferred", "Deferred (Quiet Hours)"

    title = models.CharField(max_length=120)
    body = models.CharField(max_length=240)
    deep_link = models.CharField(max_length=255, default="/feed", help_text="App/site path e.g. /feed, /sug, /library, /communities")
    audience = models.CharField(max_length=20, choices=Audience.choices, default=Audience.ALL)
    university = models.CharField(max_length=16, blank=True)
    inactive_days = models.PositiveIntegerField(default=7)
    is_promotional = models.BooleanField(default=True, help_text="Enforces 1/day cap, Africa/Lagos quiet hours, and opt-out.")

    status = models.CharField(max_length=16, choices=Status.choices, default=Status.DRAFT)
    sent_count = models.PositiveIntegerField(default=0)
    skipped_count = models.PositiveIntegerField(default=0)
    failed_count = models.PositiveIntegerField(default=0)
    created_by = models.ForeignKey(User, on_delete=models.SET_NULL, null=True, blank=True, related_name="+")
    created_at = models.DateTimeField(auto_now_add=True)
    sent_at = models.DateTimeField(null=True, blank=True)

    class Meta:
        ordering = ["-created_at"]

    def __str__(self):
        return f"[{self.status.upper()}] {self.title}"


class PromoPushLog(models.Model):
    """Tracks per-user promotional push timestamps to enforce the daily frequency cap (§15.3)."""

    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name="promo_push_logs")
    broadcast = models.ForeignKey(PushBroadcast, on_delete=models.SET_NULL, null=True, blank=True)
    sent_at = models.DateTimeField(auto_now_add=True, db_index=True)

    class Meta:
        ordering = ["-sent_at"]
