from django.urls import path

from . import views

urlpatterns = [
    path("universities/", views.UniversityListView.as_view(), name="university-list"),
    path("departments/", views.DepartmentListView.as_view(), name="department-list"),
    path("app-version/", views.app_version_view, name="app-version"),
]
