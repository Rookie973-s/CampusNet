from rest_framework import serializers

from .models import Department, University


class UniversitySerializer(serializers.ModelSerializer):
    faculty_count = serializers.SerializerMethodField()
    member_count = serializers.SerializerMethodField()
    post_count = serializers.SerializerMethodField()

    class Meta:
        model = University
        fields = [
            "code", "short_name", "name", "location", "tagline",
            "primary_color", "accent_color", "secondary_color",
            "faculty_count", "member_count", "post_count",
        ]

    def get_faculty_count(self, obj):
        return Department.objects.filter(university=obj.code).count()

    def get_member_count(self, obj):
        from django.contrib.auth import get_user_model
        return get_user_model().objects.filter(is_active=True, university=obj.code).count()

    def get_post_count(self, obj):
        from questions.models import Question
        return Question.objects.filter(university=obj.code).count()


class DepartmentSerializer(serializers.ModelSerializer):
    sub_departments = serializers.SerializerMethodField()

    class Meta:
        model = Department
        fields = ["id", "university", "name", "color", "count", "sub_departments"]

    def get_sub_departments(self, obj):
        return [
            {"id": d.id, "name": d.name}
            for d in obj.academic_departments.all().order_by("name")
        ]
