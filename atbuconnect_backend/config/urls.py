"""
Root URL configuration for the CampusNetwork (Cenet) backend.

All API routes are namespaced under /api/. Each app owns its own
urls.py which is included here.
"""

from django.conf import settings
from django.contrib import admin
from django.http import Http404, HttpResponse
from django.urls import include, path, re_path
from django.views.static import serve

from config import seo as seo_views
from departments.admin_tenancy import switch_admin_campus_view


def cached_media_serve(request, path, document_root=None, show_indexes=False):
    """Serve public media from PostgreSQL (`StoredMediaFile`) with disk fallback.

    Guarantees uploaded avatars, post images, community covers & ad creatives stay
    100% synced across Android, iOS & Website regardless of host disk volatility.
    """
    clean = str(path or "").replace("\\", "/").lstrip("/")
    if clean:
        from media_app.models import StoredMediaFile
        blob = StoredMediaFile.objects.filter(name=clean, is_private=False).first()
        if blob is not None:
            raw = bytes(blob.data)
            resp = HttpResponse(raw, content_type=blob.content_type or "application/octet-stream")
            resp["Content-Length"] = str(len(raw))
            resp["Cache-Control"] = "public, max-age=31536000, immutable"
            resp["X-Content-Type-Options"] = "nosniff"
            return resp
    # Fallback to local disk for any pre-existing legacy media files
    try:
        response = serve(request, path, document_root=document_root, show_indexes=show_indexes)
    except Http404:
        raise
    if response.status_code == 200:
        response.setdefault("Cache-Control", "public, max-age=31536000, immutable")
    return response


api_urlpatterns = [
    # Auth, users, profiles, verification, SUG directory
    path("", include("accounts.urls")),
    # Departments / faculties
    path("", include("departments.urls")),
    # Questions, comments/answers, votes, likes, bookmarks, mentions
    path("", include("questions.urls")),
    # SUG applications (ApplyPage.jsx)
    path("", include("staffapp.urls")),
    # Media posts
    path("", include("media_app.urls")),
    # Notifications
    path("", include("notifications.urls")),
    # Academic PDF library
    path("library/", include("library.urls")),
    # Communities (Module 1)
    path("", include("communities.urls")),
    # SUG Chat system (Module 4)
    path("", include("chat.urls")),
    # Advertising & Ad Tracking (Module 3)
    path("", include("advertising.urls")),
    # Live SEO Sitemap & Quora/Reddit-style SSR pages for search engine crawlers
    path("seo/sitemap.xml", seo_views.sitemap_xml_view, name="seo-sitemap"),
    path("seo/home/", seo_views.seo_home_or_feed_view, {"mode": "home"}, name="seo-home"),
    path("seo/feed/", seo_views.seo_home_or_feed_view, {"mode": "feed"}, name="seo-feed"),
    path("seo/q/<str:lookup>/", seo_views.seo_question_view, name="seo-question"),
    path("seo/community/<slug:slug>/", seo_views.seo_community_view, name="seo-community"),
    path("seo/campus/<str:code>/", seo_views.seo_campus_view, name="seo-campus"),
]

urlpatterns = [
    path("admin/switch-campus/<str:code>/", switch_admin_campus_view, name="switch-admin-campus"),
    path("admin/", admin.site.urls),
    # Versioned API (/api/v1/...) + backward-compatible unversioned alias (/api/...)
    path("api/v1/", include(api_urlpatterns)),
    path("api/", include(api_urlpatterns)),
]

if not getattr(settings, "USE_S3_MEDIA", False):
    # Serve public media from PostgreSQL StoredMediaFile (with disk fallback) in both dev & production
    urlpatterns += [
        re_path(r"^media/(?P<path>.*)$", cached_media_serve, {"document_root": settings.MEDIA_ROOT}),
    ]
