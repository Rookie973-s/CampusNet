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
