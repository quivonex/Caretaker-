"""Admin customer details, OTP e-mails and the in-app assistant."""
from io import StringIO
from unittest import mock

from django.core import mail
from django.core.management import call_command
from django.test import TestCase, override_settings
from rest_framework.test import APIClient

from apps.accounts.models import User


class AdminCustomerTests(TestCase):
    @classmethod
    def setUpTestData(cls):
        call_command("seed_dummy_data", stdout=StringIO())
        User.objects.create_user(email="newcust@example.com", password="x",
                                 role="CUSTOMER", first_name="New", phone="9111111111")

    def client_for(self, handle):
        client = APIClient()
        client.force_authenticate(User.objects.get(email=f"{handle}@example.com"))
        return client

    def test_list_has_all_customers_with_details(self):
        res = self.client_for("superadmin").post("/api/customers/admin/list/", {}, format="json")
        self.assertEqual(res.status_code, 200)
        rows = res.json()["data"]
        emails = {r["email"] for r in rows}
        self.assertIn("newcust@example.com", emails)  # no activity yet, still listed
        row = next(r for r in rows if r["email"] == "customer1@example.com")
        self.assertTrue(row["full_name"])
        self.assertTrue(row["phone"])
        self.assertGreaterEqual(row["care_requests_count"], 1)
        self.assertGreaterEqual(row["patients_count"], 1)

    def test_search_and_detail(self):
        client = self.client_for("cadmin1")
        rows = client.post("/api/customers/admin/list/", {"search": "newcust"},
                           format="json").json()["data"]
        self.assertEqual(rows, [])
        rows = client.post("/api/customers/admin/list/", {"search": "customer1"},
                          format="json").json()["data"]
        self.assertEqual(len(rows), 1)
        cid = User.objects.get(email="customer1@example.com").id
        res = client.post("/api/customers/admin/detail/", {"customer_id": cid}, format="json")
        self.assertEqual(res.status_code, 200)
        data = res.json()["data"]
        for key in ("addresses", "patients", "care_requests", "equipment_requests",
                    "payments", "complaints", "subscriptions"):
            self.assertIn(key, data)
        self.assertTrue(data["patients"])
        self.assertTrue(data["care_requests"])

    def test_customers_cannot_list(self):
        res = self.client_for("customer1").post("/api/customers/admin/list/", {}, format="json")
        self.assertEqual(res.status_code, 403)

    # ---------------- OTP e-mail ----------------
    def test_login_otp_mail_is_sent(self):
        res = APIClient().post("/api/accounts/login/send-otp/",
                               {"email": "customer1@example.com"}, format="json")
        self.assertEqual(res.status_code, 200)
        self.assertEqual(len(mail.outbox), 1)
        self.assertIn("OTP", mail.outbox[0].body)
        self.assertEqual(mail.outbox[0].to, ["customer1@example.com"])

    @override_settings(DEBUG=True)
    def test_otp_mail_failure_shows_reason(self):
        with mock.patch("django.core.mail.EmailMultiAlternatives.send",
                        side_effect=OSError("535 bad credentials")):
            res = APIClient().post("/api/accounts/send-otp/", {
                "email": "customer1@example.com", "purpose": "PASSWORD_RESET"}, format="json")
        self.assertEqual(res.status_code, 500)
        self.assertIn("535", res.json()["message"])

    # ---------------- assistant ----------------
    def test_assistant_customer_and_caretaker(self):
        customer = self.client_for("customer1")
        res = customer.post("/api/ai-assistant/ask/",
                            {"message": "request form kasa bharava?"}, format="json")
        data = res.json()["data"]
        self.assertIn("care request form", data["reply"])
        self.assertEqual(data["action"]["route"], "/care-requests")
        again = customer.post("/api/ai-assistant/ask/", {
            "message": "oxygen machine rent", "session_id": data["session_id"]},
            format="json").json()["data"]
        self.assertEqual(again["session_id"], data["session_id"])
        self.assertEqual(again["action"]["route"], "/equipment")
        complaint = customer.post("/api/ai-assistant/ask/", {"message": "takrar kashi karaychi"},
                                  format="json").json()["data"]
        self.assertEqual(complaint["action"]["route"], "/complaints")

        caretaker = self.client_for("caretaker1")
        job = caretaker.post("/api/ai-assistant/ask/", {"message": "how to accept request"},
                             format="json").json()["data"]
        self.assertEqual(job["action"]["route"], "/assignments")
        att = caretaker.post("/api/ai-assistant/ask/", {"message": "check in kasa"},
                             format="json").json()["data"]
        self.assertEqual(att["action"]["route"], "/attendance")
        welcome = caretaker.post("/api/ai-assistant/welcome/").json()["data"]
        self.assertTrue(welcome["suggestions"])
