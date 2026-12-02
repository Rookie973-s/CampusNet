"""Multi-university tenant isolation & ATBU backwards-compatibility tests for CNET."""

from datetime import timedelta
from decimal import Decimal

from django.contrib.auth import get_user_model
from django.test import TestCase
from django.utils import timezone
from rest_framework.test import APIClient

from advertising.models import Campaign
from communities.models import Community, CommunityMembership
from departments.models import Department
from questions.models import Question

User = get_user_model()


class MultiUniversityIsolationTests(TestCase):
    def setUp(self):
        self.client = APIClient()
        self.atbu_user = User.objects.create_user(
            username="atbu_student",
            email="atbu@example.com",
            password="StrongPassword123!",
            first_name="Musa",
            last_name="Atbu",
            university="atbu",
        )
        self.fuhsa_user = User.objects.create_user(
            username="fuhsa_student",
            email="fuhsa@example.com",
            password="StrongPassword123!",
            first_name="Amina",
            last_name="Fuhsa",
            university="fuhsa",
        )
        self.sazu_user = User.objects.create_user(
            username="sazu_student",
            email="sazu@example.com",
            password="StrongPassword123!",
            first_name="Ibrahim",
            last_name="Sazu",
            university="sazu",
        )
        self.fuhsa_sug = User.objects.create_user(
            username="fuhsa_sug",
            email="sug@fuhsa.example.com",
            password="StrongPassword123!",
            first_name="Dr",
            last_name="Azare",
            university="fuhsa",
            is_verified_staff=True,
            role=User.Role.STAFF,
        )

    def test_universities_endpoint_and_seeded_faculties_per_university(self):
        res = self.client.get("/api/universities/")
        self.assertEqual(res.status_code, 200)
        codes = [u["code"] for u in res.json()]
        self.assertEqual(codes, ["atbu", "fuhsa", "sazu"])

        # Each university receives ONLY its own faculties
        atbu_depts = [d["name"] for d in self.client.get("/api/departments/", HTTP_X_UNIVERSITY="atbu").json()]
        fuhsa_depts = [d["name"] for d in self.client.get("/api/departments/", HTTP_X_UNIVERSITY="fuhsa").json()]
        sazu_depts = [d["name"] for d in self.client.get("/api/departments/", HTTP_X_UNIVERSITY="sazu").json()]

        self.assertTrue(len(atbu_depts) > 0)
        self.assertEqual(
            fuhsa_depts,
            [
                "Faculty of Allied Health Sciences",
                "Faculty of Basic Clinical Sciences",
                "Faculty of Basic Medical Sciences",
                "Faculty of Clinical Sciences",
                "Faculty of Dentistry",
                "Faculty of Integrated Health Sciences",
                "Faculty of Science",
            ],
        )
        self.assertEqual(
            sazu_depts,
            [
                "Faculty of Agriculture",
                "Faculty of Arts",
                "Faculty of Basic Medical Sciences",
                "Faculty of Education",
                "Faculty of Law",
                "Faculty of Management Sciences",
                "Faculty of Pharmaceutical Sciences",
                "Faculty of Science",
                "Faculty of Social Sciences",
            ],
        )

    def test_registration_binds_university_and_official_community(self):
        res = self.client.post(
            "/api/auth/register/",
            {
                "first_name": "Zainab",
                "last_name": "Azare",
                "username": "zainab_fuhsa",
                "email": "zainab@fuhsa.example.com",
                "password": "StrongPassword123!",
                "confirm_password": "StrongPassword123!",
                "university": "fuhsa",
            },
            format="json",
        )
        self.assertEqual(res.status_code, 201, res.content)
        self.assertEqual(res.json()["user"]["university"], "fuhsa")

        # Auto-followed FUHSA official community, NOT ATBU's
        fuhsa_official = Community.objects.get(slug="campusnetwork-fuhsa")
        self.assertEqual(fuhsa_official.university, "fuhsa")
        self.assertTrue(
            CommunityMembership.objects.filter(
                community=fuhsa_official,
                user__username="zainab_fuhsa",
            ).exists()
        )
        self.assertFalse(
            CommunityMembership.objects.filter(
                community__slug="campusnetwork",
                user__username="zainab_fuhsa",
            ).exists()
        )

    def test_strict_feed_isolation_and_spoofed_header_resistance(self):
        q_atbu = Question.objects.create(
            author=self.atbu_user,
            university="atbu",
            title="ATBU Yelwa Campus Timetable",
            body="When does Yelwa registration start?",
        )
        q_fuhsa = Question.objects.create(
            author=self.fuhsa_user,
            university="fuhsa",
            title="FUHSA Azare MBBS Clinicals",
            body="Anatomy lab schedule for Azare students.",
        )
        q_sazu = Question.objects.create(
            author=self.sazu_user,
            university="sazu",
            title="SAZU Gadau Law Library",
            body="Where is the Gadau Law reading room?",
        )

        # Guest with X-University: fuhsa sees ONLY FUHSA questions
        r_guest_fuhsa = self.client.get("/api/questions/", HTTP_X_UNIVERSITY="fuhsa")
        self.assertEqual(r_guest_fuhsa.status_code, 200)
        ids_fuhsa = {item["id"] for item in r_guest_fuhsa.json()["results"]}
        self.assertIn(q_fuhsa.pk, ids_fuhsa)
        self.assertNotIn(q_atbu.pk, ids_fuhsa)
        self.assertNotIn(q_sazu.pk, ids_fuhsa)

        # Authenticated FUHSA user trying to spoof HTTP_X_UNIVERSITY="atbu" is STILL locked to FUHSA!
        self.client.force_authenticate(self.fuhsa_user)
        r_spoof = self.client.get("/api/questions/", HTTP_X_UNIVERSITY="atbu")
        self.assertEqual(r_spoof.status_code, 200)
        ids_spoof = {item["id"] for item in r_spoof.json()["results"]}
        self.assertIn(q_fuhsa.pk, ids_spoof)
        self.assertNotIn(q_atbu.pk, ids_spoof)
        self.assertNotIn(q_sazu.pk, ids_spoof)

        # Direct detail access to another university's post returns 404
        self.assertEqual(self.client.get(f"/api/questions/{q_atbu.pk}/").status_code, 404)

    def test_universal_search_and_communities_isolated(self):
        Question.objects.create(
            author=self.atbu_user,
            university="atbu",
            title="UniqueTermX ATBU Post",
            body="Testing ATBU search isolation.",
        )
        Question.objects.create(
            author=self.sazu_user,
            university="sazu",
            title="UniqueTermX SAZU Post",
            body="Testing SAZU search isolation.",
        )
        Community.objects.create(
            name="UniqueTermX ATBU Club",
            slug="uniquetermx-atbu-club",
            description="ATBU student club.",
            creator=self.atbu_user,
            university="atbu",
        )
        Community.objects.create(
            name="UniqueTermX SAZU Club",
            slug="uniquetermx-sazu-club",
            description="SAZU student club.",
            creator=self.sazu_user,
            university="sazu",
        )

        self.client.force_authenticate(self.sazu_user)
        r = self.client.get("/api/search/?q=UniqueTermX")
        self.assertEqual(r.status_code, 200)
        data = r.json()
        post_titles = [p["title"] for p in data["posts"]]
        comm_names = [c["name"] for c in data["communities"]]
        self.assertIn("UniqueTermX SAZU Post", post_titles)
        self.assertNotIn("UniqueTermX ATBU Post", post_titles)
        self.assertIn("UniqueTermX SAZU Club", comm_names)
        self.assertNotIn("UniqueTermX ATBU Club", comm_names)

    def test_cross_university_sug_chat_blocked(self):
        self.client.force_authenticate(self.atbu_user)
        r = self.client.post(
            "/api/chats/start/",
            {"sug_id": self.fuhsa_sug.pk},
            format="json",
        )
        self.assertEqual(r.status_code, 403)

    def test_ads_served_only_within_university(self):
        today = timezone.localdate()
        Campaign.objects.create(
            advertiser=self.fuhsa_user,
            university="fuhsa",
            name="FUHSA Stethoscope Promo",
            headline="Discount Littmann Stethoscopes",
            description="Available at Azare campus gate.",
            status=Campaign.Status.ACTIVE,
            payment_status=Campaign.PaymentStatus.PAID,
            placements=["feed"],
            start_date=today,
            end_date=today + timedelta(days=7),
            total_budget=Decimal("1500.00"),
        )

        # ATBU user should NOT receive FUHSA ads
        r_atbu = self.client.get("/api/ads/serve/?placement=feed", HTTP_X_UNIVERSITY="atbu")
        self.assertEqual(r_atbu.status_code, 200)
        self.assertEqual(r_atbu.json(), [])

        # FUHSA guest DOES receive FUHSA ads
        r_fuhsa = self.client.get("/api/ads/serve/?placement=feed", HTTP_X_UNIVERSITY="fuhsa")
        self.assertEqual(r_fuhsa.status_code, 200)
        self.assertEqual(len(r_fuhsa.json()), 1)
        self.assertEqual(r_fuhsa.json()[0]["headline"], "Discount Littmann Stethoscopes")

    def test_shared_username_across_universities_and_globally_unique_email(self):
        # 1. Register 'shared_handle' in ATBU -> 201
        r1 = self.client.post(
            "/api/auth/register/",
            {
                "first_name": "Ali",
                "last_name": "Atbu",
                "username": "shared_handle",
                "email": "ali.atbu@example.com",
                "password": "StrongPassword123!",
                "confirm_password": "StrongPassword123!",
                "university": "atbu",
            },
            format="json",
        )
        self.assertEqual(r1.status_code, 201, r1.content)

        # 2. Register SAME username 'shared_handle' in FUHSA with a different email -> 201
        r2 = self.client.post(
            "/api/auth/register/",
            {
                "first_name": "Ali",
                "last_name": "Fuhsa",
                "username": "shared_handle",
                "email": "ali.fuhsa@example.com",
                "password": "OtherPassword123!",
                "confirm_password": "OtherPassword123!",
                "university": "fuhsa",
            },
            format="json",
        )
        self.assertEqual(r2.status_code, 201, r2.content)

        # 3. Duplicate username in SAME university (FUHSA) -> 400
        r3 = self.client.post(
            "/api/auth/register/",
            {
                "first_name": "Another",
                "last_name": "Fuhsa",
                "username": "shared_handle",
                "email": "another.fuhsa@example.com",
                "password": "OtherPassword123!",
                "confirm_password": "OtherPassword123!",
                "university": "fuhsa",
            },
            format="json",
        )
        self.assertEqual(r3.status_code, 400)

        # 4. Duplicate EMAIL across universities (ATBU email reused in SAZU) -> 400
        r4 = self.client.post(
            "/api/auth/register/",
            {
                "first_name": "Dup",
                "last_name": "Email",
                "username": "unique_sazu_handle",
                "email": "ali.atbu@example.com",
                "password": "OtherPassword123!",
                "confirm_password": "OtherPassword123!",
                "university": "sazu",
            },
            format="json",
        )
        self.assertEqual(r4.status_code, 400)

        # 5. Campus-scoped login with shared username routes to the matching university user!
        login_fuhsa = self.client.post(
            "/api/auth/login/",
            {"username": "shared_handle", "password": "OtherPassword123!"},
            format="json",
            HTTP_X_UNIVERSITY="fuhsa",
        )
        self.assertEqual(login_fuhsa.status_code, 200, login_fuhsa.content)
        self.assertEqual(login_fuhsa.json()["user"]["university"], "fuhsa")

        login_atbu = self.client.post(
            "/api/auth/login/",
            {"username": "shared_handle", "password": "StrongPassword123!"},
            format="json",
            HTTP_X_UNIVERSITY="atbu",
        )
        self.assertEqual(login_atbu.status_code, 200, login_atbu.content)
        self.assertEqual(login_atbu.json()["user"]["university"], "atbu")

    def test_django_admin_campus_workspace_switcher(self):
        from django.test import Client
        admin_user = User.objects.create_superuser(
            username="super_admin_cnet",
            email="super@campusnetwork.com.ng",
            password="AdminPassword123!",
        )
        web = Client()
        web.force_login(admin_user)

        # Switch admin workspace to FUHSA
        sw = web.get("/admin/switch-campus/fuhsa/?next=/admin/accounts/user/")
        self.assertEqual(sw.status_code, 302)

        page = web.get("/admin/accounts/user/")
        self.assertEqual(page.status_code, 200)
        body = page.content.decode("utf-8")
        self.assertIn("fuhsa_student", body)
        self.assertNotIn("atbu_student", body)
        self.assertNotIn("sazu_student", body)

        # Switch back to All Campuses
        web.get("/admin/switch-campus/all/?next=/admin/accounts/user/")
        page_all = web.get("/admin/accounts/user/")
        body_all = page_all.content.decode("utf-8")
        self.assertIn("fuhsa_student", body_all)
        self.assertIn("atbu_student", body_all)
        self.assertIn("sazu_student", body_all)

    def test_og_admin_exclusive_privileges_and_isolation_for_regular_users(self):
        from communities.services import ensure_official_community
        from departments.views import ensure_university_catalog_seeded

        ensure_university_catalog_seeded("fuhsa")

        og = User.objects.create_user(
            username="cenetadmin",
            email="rookiepondeck@gmail.com",
            password="OgPassword123!",
            first_name="CENET",
            last_name="Admin",
            university="atbu",
        )
        # Regular student on ATBU cannot switch campuses or upload PDFs globally
        self.client.force_authenticate(self.atbu_user)
        r_reg_me = self.client.get("/api/auth/me/")
        self.assertFalse(r_reg_me.json()["is_og_admin"])
        r_reg_perm = self.client.get("/api/library/permissions/")
        self.assertFalse(r_reg_perm.json()["can_upload"])
        self.assertFalse(r_reg_perm.json()["is_global_uploader"])

        # OG Admin can switch campuses via X-University, see FUHSA posts, and delete them
        q_fuhsa = Question.objects.create(
            author=self.fuhsa_user,
            university="fuhsa",
            department=Department.objects.filter(university="fuhsa").first(),
            title="FUHSA Post for OG Check",
            body="Checking OG multi-campus moderation.",
        )
        self.client.force_authenticate(og)
        r_og_me = self.client.get("/api/auth/me/")
        self.assertTrue(r_og_me.json()["is_og_admin"])

        r_og_fuhsa = self.client.get("/api/questions/", HTTP_X_UNIVERSITY="fuhsa")
        self.assertEqual(r_og_fuhsa.status_code, 200)
        results = r_og_fuhsa.json()["results"]
        self.assertTrue(any(q["id"] == q_fuhsa.pk for q in results))
        # Also verify dept_color is returned on Question items
        matched_q = next(q for q in results if q["id"] == q_fuhsa.pk)
        self.assertEqual(matched_q["dept_color"], q_fuhsa.department.color)

        # OG Admin has global PDF upload permissions without a ClassRepresentative row
        r_og_perm = self.client.get("/api/library/permissions/", HTTP_X_UNIVERSITY="fuhsa")
        self.assertTrue(r_og_perm.json()["can_upload"])
        self.assertTrue(r_og_perm.json()["is_global_uploader"])

        # OG Admin can create a course & upload a real PDF (stored in DatabasePrivateStorage, NO S3 500!)
        from django.core.files.uploadedfile import SimpleUploadedFile
        from library.models import AcademicDepartment
        fuhsa_fac = Department.objects.filter(university="fuhsa").first()
        sub_dept, _ = AcademicDepartment.objects.get_or_create(faculty=fuhsa_fac, name="Anatomy")
        r_course = self.client.post(
            "/api/library/courses/",
            {"code": "ANA 301", "title": "Gross Anatomy", "level": 300, "department": sub_dept.pk},
            format="json",
            HTTP_X_UNIVERSITY="fuhsa",
        )
        self.assertEqual(r_course.status_code, 201, r_course.content)
        course_id = r_course.json()["id"]
        minimal_pdf = (
            b"%PDF-1.4\n1 0 obj<</Type/Catalog/Pages 2 0 R>>endobj\n"
            b"2 0 obj<</Type/Pages/Kids[3 0 R]/Count 1>>endobj\n"
            b"3 0 obj<</Type/Page/MediaBox[0 0 200 200]/Parent 2 0 R>>endobj\n"
            b"xref\n0 4\n0000000000 65535 f \n0000000009 00000 n \n"
            b"0000000054 00000 n \n0000000105 00000 n \n"
            b"trailer<</Size 4/Root 1 0 R>>\nstartxref\n170\n%%EOF\n"
        )
        r_pdf = self.client.post(
            "/api/library/documents/",
            {
                "course": course_id,
                "title": "ANA 301 Lecture 1",
                "description": "Introductory anatomy notes",
                "file": SimpleUploadedFile("ana301.pdf", minimal_pdf, content_type="application/pdf"),
            },
            format="multipart",
            HTTP_X_UNIVERSITY="fuhsa",
        )
        self.assertEqual(r_pdf.status_code, 201, r_pdf.content)
        doc_id = r_pdf.json()["id"]
        r_dl = self.client.get(f"/api/library/documents/{doc_id}/file/", HTTP_X_UNIVERSITY="fuhsa")
        self.assertEqual(r_dl.status_code, 200)

        # OG Admin can delete a post on FUHSA without being verified
        r_del = self.client.delete(f"/api/questions/{q_fuhsa.pk}/", HTTP_X_UNIVERSITY="fuhsa")
        self.assertEqual(r_del.status_code, 204)

        # OG Admin owns official communities across all 3 universities
        for code in ("atbu", "fuhsa", "sazu"):
            comm = ensure_official_community(university=code)
            self.assertEqual(comm.creator_id, og.pk)

    def test_sug_application_blocks_duplicate_email_for_regular_users(self):
        from django.core.files.uploadedfile import SimpleUploadedFile
        from departments.views import ensure_university_catalog_seeded

        ensure_university_catalog_seeded("fuhsa")
        fac = Department.objects.filter(university="fuhsa").first()
        png_bytes = (
            b"\x89PNG\r\n\x1a\n\x00\x00\x00\rIHDR\x00\x00\x00\x01\x00\x00\x00\x01"
            b"\x08\x02\x00\x00\x00\x90wS\xde\x00\x00\x00\x0cIDATx\x9cc\xf8\xcf\xc0"
            b"\x00\x00\x03\x01\x01\x00\x18\xdd\x8d\xb0\x00\x00\x00\x00IEND\xaeB`\x82"
        )
        # Regular user cannot submit SUG application using another user's email
        self.client.force_authenticate(self.fuhsa_user)
        r_dup = self.client.post(
            "/api/applications/",
            {
                "first_name": "Test",
                "last_name": "Rep",
                "email": self.atbu_user.email,
                "phone": "08012345678",
                "department": fac.pk,
                "role_title": "Director of Academics",
                "bio": "Student leader",
                "why": "Serve students",
                "supporting_document": SimpleUploadedFile("id.png", png_bytes, content_type="image/png"),
            },
            format="multipart",
            HTTP_X_UNIVERSITY="fuhsa",
        )
        self.assertEqual(r_dup.status_code, 400)
        self.assertIn("email", r_dup.json())

    def test_student_verification_accepts_academic_department_pk(self):
        from io import BytesIO
        from PIL import Image
        from django.core.files.uploadedfile import SimpleUploadedFile
        from departments.views import ensure_university_catalog_seeded
        from library.models import AcademicDepartment

        ensure_university_catalog_seeded("fuhsa")
        fuhsa_fac = Department.objects.filter(university="fuhsa").first()
        sub_dept, _ = AcademicDepartment.objects.get_or_create(faculty=fuhsa_fac, name="Nursing Science")
        buf = BytesIO()
        Image.new("RGB", (10, 10), color=(37, 99, 235)).save(buf, format="PNG")
        png_bytes = buf.getvalue()
        self.client.force_authenticate(self.fuhsa_user)
        # Sending AcademicDepartment.pk in `department` must resolve cleanly instead of "Invalid pk"
        r = self.client.post(
            "/api/verification/apply/",
            {
                "faculty": fuhsa_fac.pk,
                "department": sub_dept.pk,
                "level": "300",
                "consent": "true",
                "supporting_document": SimpleUploadedFile("id.png", png_bytes, content_type="image/png"),
            },
            format="multipart",
            HTTP_X_UNIVERSITY="fuhsa",
        )
        self.assertEqual(r.status_code, 201, r.content)
        self.assertEqual(r.json()["department_name"], "Nursing Science")

    def test_university_levels_and_app_version_endpoint(self):
        from departments.models import AppRelease

        # Library catalog levels: FUHSA & SAZU only 100..400, ATBU 100..500
        self.client.force_authenticate(self.fuhsa_user)
        r_fuhsa = self.client.get("/api/library/catalog/")
        self.assertEqual(r_fuhsa.status_code, 200)
        self.assertEqual(r_fuhsa.json()["levels"], [100, 200, 300, 400])

        self.client.force_authenticate(self.sazu_user)
        r_sazu = self.client.get("/api/library/catalog/")
        self.assertEqual(r_sazu.status_code, 200)
        self.assertEqual(r_sazu.json()["levels"], [100, 200, 300, 400])

        self.client.force_authenticate(self.atbu_user)
        r_atbu = self.client.get("/api/library/catalog/")
        self.assertEqual(r_atbu.status_code, 200)
        self.assertEqual(r_atbu.json()["levels"], [100, 200, 300, 400, 500])

        # AppRelease version endpoint
        AppRelease.objects.create(
            platform="android",
            latest_version="2.1.0",
            latest_build=3,
            min_supported_build=1,
            apk_url="https://example.com/campusnetwork-2.1.0.apk",
            release_notes="Multi-university & push notifications.",
        )
        r_ver = self.client.get("/api/app-version/")
        self.assertEqual(r_ver.status_code, 200)
        self.assertEqual(r_ver.json()["latest_version"], "2.1.0")
        self.assertEqual(r_ver.json()["latest_build"], 3)
        self.assertEqual(r_ver.json()["apk_url"], "https://example.com/campusnetwork-2.1.0.apk")
