"""Centralized notification creation, Expo/FCM push dispatch, Brevo email broadcasts,
and engagement push automation (§15.1–§15.3)."""

from datetime import timedelta, timezone as dt_timezone
import json
import logging
import threading
import time
import urllib.request

from django.conf import settings
from django.contrib.auth import get_user_model
from django.core.signing import TimestampSigner
from django.db.models import Q
from django.utils import timezone

from .models import EmailBroadcast, Notification, PromoPushLog, PushBroadcast, PushToken

logger = logging.getLogger(__name__)
EXPO_PUSH_URL = "https://exp.host/--/api/v2/push/send"
FCM_LEGACY_URL = "https://fcm.googleapis.com/fcm/send"
WAT_TZ = dt_timezone(timedelta(hours=1))  # Africa/Lagos (UTC+1, no DST)


def is_lagos_quiet_hours(now=None) -> bool:
    """Return True during Africa/Lagos quiet hours (22:00–07:00 WAT) per §15.3."""
    current = (now or timezone.now()).astimezone(WAT_TZ)
    return current.hour >= 22 or current.hour < 7


def make_unsubscribe_url(user) -> str:
    signer = TimestampSigner(salt="cn-marketing-unsub")
    token = signer.sign(str(user.pk))
    api_origin = getattr(settings, "API_PUBLIC_URL", "https://api.campusnetwork.com.ng").rstrip("/")
    return f"{api_origin}/api/auth/unsubscribe/?token={token}"


def audience_queryset(audience: str, university: str = "", inactive_days: int = 7, *, require_email: bool = False):
    User = get_user_model()
    qs = User.objects.filter(is_active=True)
    if require_email:
        qs = qs.exclude(email="").exclude(email__isnull=True)
    if audience == "university" and university:
        qs = qs.filter(university=university.strip().lower())
    elif audience == "verified":
        qs = qs.filter(Q(is_verified_student=True) | Q(is_verified_staff=True))
    elif audience == "inactive":
        cutoff = timezone.now() - timedelta(days=max(1, int(inactive_days or 7)))
        qs = qs.filter(Q(last_seen__lt=cutoff) | Q(last_seen__isnull=True, date_joined__lt=cutoff))
    return qs


def _dispatch_push_tokens(tokens, title, body, data):
    """Fire-and-forget Expo Push & FCM dispatch in a daemon thread so requests never block."""
    if not tokens:
        return
    expo_msgs = []
    fcm_tokens = []
    for tok in tokens:
        if not tok:
            continue
        if tok.startswith("ExponentPushToken[") or tok.startswith("ExpoPushToken["):
            expo_msgs.append({
                "to": tok,
                "sound": "default",
                "title": title,
                "body": body,
                "data": data,
                "priority": "high",
            })
        else:
            fcm_tokens.append(tok)

    if expo_msgs:
        try:
            req = urllib.request.Request(
                EXPO_PUSH_URL,
                data=json.dumps(expo_msgs).encode("utf-8"),
                headers={"Accept": "application/json", "Content-Type": "application/json"},
                method="POST",
            )
            with urllib.request.urlopen(req, timeout=6):
                pass
        except Exception as exc:
            logger.debug("Expo push dispatch skipped/failed: %s", exc)

    fcm_key = (getattr(settings, "FCM_SERVER_KEY", "") or "").strip()
    if fcm_tokens and fcm_key:
        try:
            payload = {
                "registration_ids": fcm_tokens[:500],
                "notification": {"title": title, "body": body, "sound": "default"},
                "data": {k: str(v) for k, v in (data or {}).items() if v is not None},
                "priority": "high",
            }
            req = urllib.request.Request(
                FCM_LEGACY_URL,
                data=json.dumps(payload).encode("utf-8"),
                headers={
                    "Authorization": f"key={fcm_key}",
                    "Content-Type": "application/json",
                },
                method="POST",
            )
            with urllib.request.urlopen(req, timeout=6):
                pass
        except Exception as exc:
            logger.debug("FCM push dispatch skipped/failed: %s", exc)


def notify(
    user,
    *,
    notif_type: str,
    text: str,
    actor=None,
    link: str = "",
    question=None,
    answer=None,
    dedupe_seconds: int = 300,
    push_title: str = "CampusNetwork",
):
    """Create a notification unless an identical unread one was just created.

    Never notifies a user about their own action (unless actor is None, e.g. welcome/system).
    """
    if user is None:
        return None
    if actor is not None and actor.pk == user.pk:
        return None

    clean_text = (text or "").strip()[:255]
    if not clean_text:
        return None

    if dedupe_seconds > 0:
        since = timezone.now() - timedelta(seconds=dedupe_seconds)
        dup_qs = Notification.objects.filter(
            user=user,
            type=notif_type,
            text=clean_text,
            link=link[:255],
            created_at__gte=since,
        )
        if actor is not None:
            dup_qs = dup_qs.filter(actor=actor)
        if dup_qs.exists():
            return None

    notif = Notification.objects.create(
        user=user,
        actor=actor,
        type=notif_type,
        text=clean_text,
        link=link[:255],
        question=question,
        answer=answer,
    )

    if not getattr(settings, "TESTING", False):
        try:
            tokens = list(PushToken.objects.filter(user=user).values_list("token", flat=True)[:5])
            if tokens:
                payload = {
                    "notification_id": notif.id,
                    "type": notif_type,
                    "link": link[:255],
                    "question_id": question.pk if question else None,
                }
                threading.Thread(
                    target=_dispatch_push_tokens,
                    args=(tokens, push_title, clean_text, payload),
                    daemon=True,
                ).start()
        except Exception:
            pass

    return notif


def _run_email_broadcast(broadcast_id: int):
    from config.security import send_platform_email

    bc = EmailBroadcast.objects.filter(pk=broadcast_id).first()
    if not bc:
        return
    recipients = audience_queryset(
        bc.audience, bc.university, bc.inactive_days, require_email=True
    ).filter(marketing_emails_opt_out=False)

    sent = 0
    failed = 0
    last_err = ""
    batch_delay = 0.0 if getattr(settings, "TESTING", False) else 0.12  # ~8 emails/sec Brevo-friendly pacing

    for user in recipients.iterator(chunk_size=100):
        try:
            unsub = make_unsubscribe_url(user)
            ok = send_platform_email(
                recipient_email=user.email,
                subject=bc.subject,
                message=bc.body,
                allow_formsubmit=False,
                headline=bc.heading,
                preheader=bc.preheader,
                cta_label=bc.cta_label,
                cta_url=bc.cta_url,
                image_url=bc.image_url,
                unsubscribe_url=unsub,
                is_marketing=True,
            )
            if ok:
                sent += 1
            else:
                failed += 1
        except Exception as exc:
            failed += 1
            last_err = str(exc)[:400]
        if batch_delay:
            time.sleep(batch_delay)

    bc.sent_count = sent
    bc.failed_count = failed
    bc.last_error = last_err
    bc.status = EmailBroadcast.Status.SENT if (sent > 0 or failed == 0) else EmailBroadcast.Status.FAILED
    bc.sent_at = timezone.now()
    bc.save(update_fields=["sent_count", "failed_count", "last_error", "status", "sent_at"])


def send_email_broadcast(broadcast: EmailBroadcast, *, async_run: bool = True):
    """Queue a Brevo-batched engagement email broadcast (§15.2)."""
    broadcast.status = EmailBroadcast.Status.SENDING
    broadcast.save(update_fields=["status"])
    if async_run and not getattr(settings, "TESTING", False):
        threading.Thread(target=_run_email_broadcast, args=(broadcast.pk,), daemon=True).start()
    else:
        _run_email_broadcast(broadcast.pk)


def send_push_broadcast(
    broadcast: PushBroadcast,
    *,
    now=None,
    force_ignore_quiet_hours: bool = False,
    daily_cap: int = 1,
) -> dict:
    """Send engagement push respecting §15.3 safeguards:
    - Quiet hours 22:00–07:00 Africa/Lagos (for promotional pushes)
    - Per-user daily promotional cap (default 1/day)
    - User promo_push_opt_out preference
    """
    current_now = now or timezone.now()
    if broadcast.is_promotional and not force_ignore_quiet_hours and is_lagos_quiet_hours(current_now):
        broadcast.status = PushBroadcast.Status.DEFERRED_QUIET
        broadcast.save(update_fields=["status"])
        return {"deferred": True, "reason": "Africa/Lagos quiet hours (22:00–07:00 WAT)", "sent": 0, "skipped": 0}

    recipients = audience_queryset(broadcast.audience, broadcast.university, broadcast.inactive_days)
    cutoff_24h = current_now - timedelta(hours=24)

    sent = 0
    skipped = 0
    failed = 0
    for user in recipients.iterator(chunk_size=100):
        if broadcast.is_promotional:
            if getattr(user, "promo_push_opt_out", False):
                skipped += 1
                continue
            recent_count = PromoPushLog.objects.filter(user=user, sent_at__gte=cutoff_24h).count()
            if recent_count >= daily_cap:
                skipped += 1
                continue
        try:
            notify(
                user,
                notif_type=Notification.Type.SYSTEM,
                text=broadcast.body,
                link=broadcast.deep_link or "/feed",
                dedupe_seconds=0,
                push_title=broadcast.title,
            )
            if broadcast.is_promotional:
                PromoPushLog.objects.create(user=user, broadcast=broadcast)
            sent += 1
        except Exception:
            failed += 1

    broadcast.sent_count = sent
    broadcast.skipped_count = skipped
    broadcast.failed_count = failed
    broadcast.status = PushBroadcast.Status.SENT
    broadcast.sent_at = current_now
    broadcast.save(update_fields=["sent_count", "skipped_count", "failed_count", "status", "sent_at"])
    return {"deferred": False, "sent": sent, "skipped": skipped, "failed": failed}


def trigger_trending_question_push(university: str = "", *, force_ignore_quiet_hours: bool = False):
    """Automated §15.3 engagement push: 'A new question needs your answer' for top recent campus question."""
    from questions.models import Question

    qs = Question.objects.order_by("-created_at")
    if university:
        qs = qs.filter(university=university)
    q = qs.first()
    if not q:
        return None
    snippet = (q.title or q.body or "Join the campus discussion")[:110]
    bc = PushBroadcast.objects.create(
        title="A new question needs your answer",
        body=snippet,
        deep_link=f"/q/{q.public_id}",
        audience=PushBroadcast.Audience.UNIVERSITY if university else PushBroadcast.Audience.ALL,
        university=university,
        is_promotional=True,
    )
    return send_push_broadcast(bc, force_ignore_quiet_hours=force_ignore_quiet_hours)
