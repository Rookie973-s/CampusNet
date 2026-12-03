"""Tests for CampusNetwork (Cenet) Quora/Reddit-style SEO sitemap, QAPage SSR, and guest deep links."""

from django.contrib.auth import get_user_model
from django.test import TestCase
from rest_framework.test import APIClient

from communities.models import Community, CommunityPost
from departments.models import Department
from departments.views import ensure_university_catalog_seeded
from questions.models import Answer, Question

User = get_user_model()


class CampusNetworkSeoTests(TestCase):
    def setUp(self):
        self.client = APIClient()
        ensure_university_catalog_seeded()
        self.atbu_user = User.objects.create_user(
            username="seo_atbu",
            email="seo_atbu@example.com",
            password="StrongPassword123!",
            first_name="Sadiq",
            last_name="Bello",
            university="atbu",
        )
        self.fuhsa_user = User.objects.create_user(
            username="seo_fuhsa",
            email="seo_fuhsa@example.com",
            password="StrongPassword123!",
            first_name="Hauwa",
            last_name="Musa",
            university="fuhsa",
        )
        self.atbu_fac = Department.objects.filter(university="atbu").first()
        self.fuhsa_fac = Department.objects.filter(university="fuhsa").first()

        self.q_atbu = Question.objects.create(
            author=self.atbu_user,
            university="atbu",
            department=self.atbu_fac,
            title="Is ATBU giving admission for 2026/2027?",
            body="Has Abubakar Tafawa Balewa University released the merit admission list on JAMB CAPS?",
        )
        Answer.objects.create(
            question=self.q_atbu,
            author=self.atbu_user,
            body="Yes, ATBU has started uploading names in batches on JAMB CAPS. Keep checking your portal.",
        )
        self.q_fuhsa = Question.objects.create(
            author=self.fuhsa_user,
            university="fuhsa",
            department=self.fuhsa_fac,
            title="FUHSA Azare cut off mark for Medicine and Nursing",
            body="What is the latest JAMB cut off mark for MBBS and Nursing Science at FUHSA?",
        )
        self.pub_comm = Community.objects.create(
            name="ATBU Admission Help",
            slug="atbu-admission-help",
            description="Official peer Q&A group for ATBU Bauchi aspirants and freshers.",
            creator=self.atbu_user,
            university="atbu",
            visibility=Community.Visibility.PUBLIC,
        )
        CommunityPost.objects.create(
            community=self.pub_comm,
            author=self.atbu_user,
            title="JAMB CAPS Checklist",
            body="Upload your O'Level results before screening.",
        )
        self.priv_comm = Community.objects.create(
            name="Private Secret Club",
            slug="private-secret-club",
            description="Private only.",
            creator=self.atbu_user,
            university="atbu",
            visibility=Community.Visibility.PRIVATE,
        )

    def test_dynamic_sitemap_includes_questions_campuses_and_public_communities(self):
        r = self.client.get("/api/seo/sitemap.xml")
        self.assertEqual(r.status_code, 200)
        self.assertIn("application/xml", r["Content-Type"])
        xml = r.content.decode("utf-8")
        self.assertIn("https://campusnetwork.com.ng/campus/atbu", xml)
        self.assertIn("https://campusnetwork.com.ng/campus/fuhsa", xml)
        self.assertIn("https://campusnetwork.com.ng/campus/sazu", xml)
        self.assertIn(f"https://campusnetwork.com.ng/q/{self.q_atbu.public_id}", xml)
        self.assertIn(f"https://campusnetwork.com.ng/q/{self.q_fuhsa.public_id}", xml)
        self.assertIn("https://campusnetwork.com.ng/communities/atbu-admission-help", xml)
        self.assertNotIn("private-secret-club", xml)

    def test_seo_question_ssr_emits_qapage_schema_and_answers(self):
        r = self.client.get(f"/api/seo/q/{self.q_atbu.public_id}/")
        self.assertEqual(r.status_code, 200)
        html = r.content.decode("utf-8")
        self.assertIn("Is ATBU giving admission for 2026/2027?", html)
        self.assertIn('"@type": "QAPage"', html)
        self.assertIn('"@type": "Question"', html)
        self.assertIn('"@type": "Answer"', html)
        self.assertIn("JAMB CAPS", html)
        self.assertIn(f'rel="canonical" href="https://campusnetwork.com.ng/q/{self.q_atbu.public_id}"', html)

    def test_seo_community_campus_home_and_feed_pages(self):
        r_comm = self.client.get("/api/seo/community/atbu-admission-help/")
        self.assertEqual(r_comm.status_code, 200)
        self.assertIn("ATBU Admission Help", r_comm.content.decode("utf-8"))

        r_priv = self.client.get("/api/seo/community/private-secret-club/")
        self.assertEqual(r_priv.status_code, 404)

        for code in ("atbu", "fuhsa", "sazu"):
            r_uni = self.client.get(f"/api/seo/campus/{code}/")
            self.assertEqual(r_uni.status_code, 200)
            self.assertIn(code.upper(), r_uni.content.decode("utf-8"))

        r_home = self.client.get("/api/seo/home/")
        self.assertEqual(r_home.status_code, 200)
        body = r_home.content.decode("utf-8")
        self.assertIn("Campus Network", body)
        self.assertIn("Cenet", body)
        self.assertIn(self.q_atbu.public_id, body)

        r_feed = self.client.get("/api/seo/feed/")
        self.assertEqual(r_feed.status_code, 200)
        self.assertIn(self.q_fuhsa.public_id, r_feed.content.decode("utf-8"))

    def test_guest_google_click_resolves_fuhsa_question_while_auth_stays_isolated(self):
        # Guest with NO X-University header (defaults to atbu) clicking a Google link to FUHSA question -> 200!
        r_guest = self.client.get(f"/api/questions/{self.q_fuhsa.public_id}/")
        self.assertEqual(r_guest.status_code, 200, r_guest.content)
        self.assertEqual(r_guest.json()["university"], "fuhsa")

        # Authenticated ATBU user still CANNOT access FUHSA question -> 404!
        self.client.force_authenticate(self.atbu_user)
        r_auth = self.client.get(f"/api/questions/{self.q_fuhsa.public_id}/")
        self.assertEqual(r_auth.status_code, 404)
