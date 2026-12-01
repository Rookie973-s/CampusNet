from django.urls import path

from . import views

urlpatterns = [
    path("universities/", views.UniversityListView.as_view(), name="university-list"),
    path("departments/", views.DepartmentListView.as_view(), name="department-list"),
]
