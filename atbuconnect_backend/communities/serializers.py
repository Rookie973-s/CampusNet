from django.core.exceptions import ValidationError as DjangoValidationError
from django.utils.timesince import timesince
from rest_framework import serializers

from accounts.serializers import UserPublicSerializer
from config.security import sanitize_rich_html, strip_html_to_text, validate_and_reencode_image

from .models import Community, CommunityMembership, CommunityPollOption, CommunityPost, CommunityPostComment


def _abs(request, file_field):
    if not file_field:
        return None
    try:
        url = file_field.url
    except Exception:
        return None
    abs_url = request.build_absolute_uri(url) if request else url
    if abs_url.startswith("http://") and not any(h in abs_url for h in ("127.0.0.1", "localhost")):
        abs_url = "https://" + abs_url[len("http://"):]
    return abs_url


class CommunitySerializer(serializers.ModelSerializer):
    avatar_url = serializers.SerializerMethodField()
    cover_url = serializers.SerializerMethodField()
    creator_info = UserPublicSerializer(source="creator", read_only=True)
    followers_count = serializers.SerializerMethodField()
    posts_count = serializers.SerializerMethodField()
    is_following = serializers.SerializerMethodField()
    my_role = serializers.SerializerMethodField()
    notif_level = serializers.SerializerMethodField()
    can_publish = serializers.SerializerMethodField()
    can_manage = serializers.SerializerMethodField()
    last_activity = serializers.SerializerMethodField()
    member_avatars = serializers.SerializerMethodField()

    class Meta:
        model = Community
        fields = [
            "id", "name", "slug", "description", "category", "accent_color",
            "visibility", "rules", "is_official", "avatar", "cover_image",
            "avatar_url", "cover_url", "creator_info", "followers_count",
            "posts_count", "is_following", "my_role", "notif_level",
            "can_publish", "can_manage", "last_activity", "member_avatars", "created_at",
        ]
        read_only_fields = ["id", "is_official", "created_at"]
        extra_kwargs = {
            "slug": {"required": False, "allow_blank": True},
            "avatar": {"write_only": True, "required": False},
            "cover_image": {"write_only": True, "required": False},
        }

    def _viewer(self):
        req = self.context.get("request")
        u = getattr(req, "user", None)
        return u if (u and u.is_authenticated) else None

    def _membership(self, obj):
        u = self._viewer()
        if not u:
            return None
        cache = getattr(obj, "_viewer_membership_cache", None)
        if cache is not None and cache[0] == u.pk:
            return cache[1]
        m = obj.memberships.filter(user=u).first()
        obj._viewer_membership_cache = (u.pk, m)
        return m

    def get_avatar_url(self, obj):
        return _abs(self.context.get("request"), obj.avatar)

    def get_cover_url(self, obj):
        return _abs(self.context.get("request"), obj.cover_image)

    def get_followers_count(self, obj):
        return getattr(obj, "n_followers", None) if hasattr(obj, "n_followers") else obj.memberships.count()

    def get_posts_count(self, obj):
        return getattr(obj, "n_posts", None) if hasattr(obj, "n_posts") else obj.posts.count()

    def get_is_following(self, obj):
        return self._membership(obj) is not None

    def get_my_role(self, obj):
        m = self._membership(obj)
        return m.role if m else None

    def get_notif_level(self, obj):
        m = self._membership(obj)
        return m.notif_level if m else None

    def get_can_publish(self, obj):
        u = self._viewer()
        if not u:
            return False
        if u.is_superuser or getattr(u, "role", None) == "admin":
            return True
        m = self._membership(obj)
        return bool(m and m.can_publish())

    def get_can_manage(self, obj):
        u = self._viewer()
        if not u:
            return False
        if u.is_superuser or getattr(u, "role", None) == "admin":
            return True
        m = self._membership(obj)
        return bool(m and m.can_manage())

    def get_last_activity(self, obj):
        latest = obj.posts.order_by("-created_at").values_list("created_at", flat=True).first()
        if not latest:
            return None
        return f"{timesince(latest).split(',')[0]} ago"

    def get_member_avatars(self, obj):
        members = obj.memberships.select_related("user").order_by("role", "-joined_at")[:4]
        return UserPublicSerializer([m.user for m in members], many=True, context=self.context).data

    def validate_name(self, v):
        v = (v or "").strip()
        if len(v) < 3:
            raise serializers.ValidationError("Community name must be at least 3 characters.")
        return v

    def validate_avatar(self, f):
        if not f:
            return f
        try:
            return validate_and_reencode_image(f, max_bytes=5 * 1024 * 1024, max_dim=512)
        except DjangoValidationError as e:
            raise serializers.ValidationError(e.messages[0])

    def validate_cover_image(self, f):
        if not f:
            return f
        try:
            return validate_and_reencode_image(f, max_bytes=8 * 1024 * 1024, max_dim=1600)
        except DjangoValidationError as e:
            raise serializers.ValidationError(e.messages[0])


class CommunityMemberSerializer(serializers.ModelSerializer):
    user = UserPublicSerializer(read_only=True)

    class Meta:
        model = CommunityMembership
        fields = ["id", "user", "role", "notif_level", "joined_at"]


class CommunityPostCommentSerializer(serializers.ModelSerializer):
    user = UserPublicSerializer(source="author", read_only=True)
    time = serializers.SerializerMethodField()
    replies = serializers.SerializerMethodField()

    class Meta:
        model = CommunityPostComment
        fields = ["id", "post", "parent", "user", "body", "body_html", "time", "created_at", "replies"]
        read_only_fields = ["id", "post", "user", "time", "created_at", "replies"]

    def get_time(self, obj):
        return f"{timesince(obj.created_at).split(',')[0]} ago"

    def get_replies(self, obj):
        if obj.parent_id is not None:
            return []
        qs = obj.replies.select_related("author", "author__department").order_by("created_at")
        return CommunityPostCommentSerializer(qs, many=True, context=self.context).data


class CommunityPostSerializer(serializers.ModelSerializer):
    user = UserPublicSerializer(source="author", read_only=True)
    image_url = serializers.SerializerMethodField()
    time = serializers.SerializerMethodField()
    likes = serializers.SerializerMethodField()
    liked = serializers.SerializerMethodField()
    reposts_count = serializers.SerializerMethodField()
    reposted = serializers.SerializerMethodField()
    bookmarks_count = serializers.SerializerMethodField()
    bookmarked = serializers.SerializerMethodField()
    comments_count = serializers.SerializerMethodField()
    can_manage = serializers.SerializerMethodField()
    community_name = serializers.CharField(source="community.name", read_only=True)
    community_slug = serializers.CharField(source="community.slug", read_only=True)
    community_accent_color = serializers.CharField(source="community.accent_color", read_only=True)
    reposted_by = serializers.SerializerMethodField()
    poll_options = serializers.SerializerMethodField()
    poll_total_votes = serializers.SerializerMethodField()
    my_poll_option = serializers.SerializerMethodField()

    class Meta:
        model = CommunityPost
        fields = [
            "id", "community", "community_name", "community_slug", "community_accent_color",
            "user", "title", "body", "body_html", "is_important",
            "image", "image_url", "time", "likes", "liked",
            "reposts_count", "reposted", "bookmarks_count", "bookmarked",
            "comments_count", "can_manage", "reposted_by",
            "poll_options", "poll_total_votes", "my_poll_option",
            "created_at", "edited_at",
        ]
        read_only_fields = ["id", "community", "user", "time", "created_at", "edited_at"]
        extra_kwargs = {
            "image": {"write_only": True, "required": False},
            "body": {"required": False, "allow_blank": True},
        }

    def get_image_url(self, obj):
        return _abs(self.context.get("request"), obj.image)

    def get_time(self, obj):
        return f"{timesince(obj.created_at).split(',')[0]} ago"

    def get_likes(self, obj):
        return obj.likes_set.count()

    def get_liked(self, obj):
        req = self.context.get("request")
        u = getattr(req, "user", None)
        return bool(u and u.is_authenticated and obj.likes_set.filter(user=u).exists())

    def get_reposts_count(self, obj):
        return obj.reposts_set.count()

    def get_reposted(self, obj):
        req = self.context.get("request")
        u = getattr(req, "user", None)
        return bool(u and u.is_authenticated and obj.reposts_set.filter(user=u).exists())

    def get_bookmarks_count(self, obj):
        return obj.bookmarks_set.count()

    def get_bookmarked(self, obj):
        req = self.context.get("request")
        u = getattr(req, "user", None)
        return bool(u and u.is_authenticated and obj.bookmarks_set.filter(user=u).exists())

    def get_reposted_by(self, obj):
        reposter = getattr(obj, "_reposted_by_user", None)
        if not reposter:
            return None
        return UserPublicSerializer(reposter, context=self.context).data

    def get_comments_count(self, obj):
        return obj.comments.count()

    def get_can_manage(self, obj):
        req = self.context.get("request")
        u = getattr(req, "user", None)
        if not (u and u.is_authenticated):
            return False
        if u.is_superuser or getattr(u, "role", None) == "admin" or obj.author_id == u.pk:
            return True
        return CommunityMembership.objects.filter(
            community_id=obj.community_id,
            user=u,
            role__in=[CommunityMembership.Role.OWNER, CommunityMembership.Role.ADMIN],
        ).exists()

    def get_poll_options(self, obj):
        opts = list(obj.poll_options.all())
        if not opts:
            return []
        total = obj.poll_votes.count()
        req = self.context.get("request")
        u = getattr(req, "user", None)
        my_opt_id = None
        if u and u.is_authenticated:
            v = obj.poll_votes.filter(user=u).first()
            my_opt_id = v.option_id if v else None
        out = []
        for o in opts:
            c = o.votes.count()
            pct = round((c / total) * 100) if total else 0
            out.append({
                "id": o.id,
                "text": o.text,
                "votes": c,
                "percent": pct,
                "voted": o.id == my_opt_id,
            })
        return out

    def get_poll_total_votes(self, obj):
        if not obj.poll_options.exists():
            return 0
        return obj.poll_votes.count()

    def get_my_poll_option(self, obj):
        req = self.context.get("request")
        u = getattr(req, "user", None)
        if not (u and u.is_authenticated) or not obj.poll_options.exists():
            return None
        v = obj.poll_votes.filter(user=u).first()
        return v.option_id if v else None

    def validate(self, attrs):
        attrs = super().validate(attrs)
        req = self.context.get("request")
        raw_poll = None
        if req is not None:
            raw_poll = req.data.getlist("poll_options") if hasattr(req.data, "getlist") else req.data.get("poll_options")
        poll_items = []
        if isinstance(raw_poll, list):
            for entry in raw_poll:
                s = str(entry or "").strip()[:140]
                if s:
                    poll_items.append(s)
        if poll_items:
            if len(poll_items) < 2:
                raise serializers.ValidationError({"poll_options": "A poll requires at least 2 options."})
            if len(poll_items) > 6:
                raise serializers.ValidationError({"poll_options": "A poll can have at most 6 options."})
        self._poll_items = poll_items

        body_val = (attrs.get("body") or "").strip()
        title_val = (attrs.get("title") or "").strip()
        if not body_val and title_val:
            attrs["body"] = title_val
        elif not body_val and not title_val and not attrs.get("image") and not poll_items:
            raise serializers.ValidationError({"body": "Please write your post or add a poll."})
        return attrs

    def create(self, validated_data):
        post = super().create(validated_data)
        for pos, text in enumerate(getattr(self, "_poll_items", [])):
            CommunityPollOption.objects.create(post=post, text=text, position=pos)
        return post

    def validate_image(self, f):
        if not f:
            return f
        try:
            return validate_and_reencode_image(f, max_bytes=8 * 1024 * 1024, max_dim=1600)
        except DjangoValidationError as e:
            raise serializers.ValidationError(e.messages[0])

    def validate(self, attrs):
        body_html = attrs.get("body_html", "")
        if body_html:
            clean = sanitize_rich_html(body_html)
            attrs["body_html"] = clean
            if not attrs.get("body"):
                attrs["body"] = strip_html_to_text(clean)
        body = (attrs.get("body") or "").strip()
        if not body:
            raise serializers.ValidationError({"body": "Post content cannot be empty."})
        attrs["body"] = body
        return attrs
