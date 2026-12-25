from decimal import Decimal
from io import StringIO

from django.core.management import call_command
from django.test import TestCase
from rest_framework.exceptions import ValidationError
from rest_framework.test import APIClient

from apps.accounts.models import User
from apps.care_requests.models import CareRequest
from apps.common.params import read_bool, read_date, read_decimal, read_id, read_ids


class WrongInputTests(TestCase):
    @classmethod
    def setUpTestData(cls):
        call_command("seed_dummy_data", stdout=StringIO())

    def client_for(self, email):
        client = APIClient()
        client.force_authenticate(User.objects.get(email=email))
        return client

    def test_read_id_rejects_lists_objects_and_accepts_valid_text(self):
        for value in (["1"], {"id": 1}, "1.5", True):
            with self.assertRaises(ValidationError):
                read_id({"id": value}, "id")
        self.assertEqual(read_id({"id": "42"}, "id"), 42)

    def test_read_decimal_rejects_nan_and_infinity(self):
        for value in ("NaN", "Infinity", "-Infinity"):
            with self.assertRaises(ValidationError):
                read_decimal({"amount": value}, "amount")
        self.assertEqual(read_decimal({"amount": "12.34"}, "amount"),
                         Decimal("12.34"))

    def test_read_bool_accepts_only_supported_values(self):
        self.assertTrue(read_bool({"value": "true"}, "value"))
        self.assertFalse(read_bool({"value": 0}, "value"))
        with self.assertRaises(ValidationError):
            read_bool({"value": "yes"}, "value")

    def test_read_date_rejects_invalid_text(self):
        self.assertEqual(str(read_date({"value": "2026-12-25"}, "value")),
                         "2026-12-25")
        with self.assertRaises(ValidationError):
            read_date({"value": "not-a-date"}, "value")

    def test_read_ids_rejects_a_bad_member(self):
        with self.assertRaises(ValidationError):
            read_ids({"ids": [1, "bad"]}, "ids")
        self.assertEqual(read_ids({"ids": ["1", "2"]}, "ids"), [1, 2])

    def test_invalid_id_response_format_and_valid_detail(self):
        client = self.client_for("customer1@example.com")
        bad = client.post("/api/care-requests/detail/",
                          {"request_id": ["1"]}, format="json")
        self.assertEqual(bad.status_code, 400)
        self.assertFalse(bad.json()["success"])
        self.assertIn("request_id", bad.json()["message"])

        request = CareRequest.objects.filter(
            customer__email="customer1@example.com").first()
        valid = client.post("/api/care-requests/detail/",
                            {"request_id": request.id}, format="json")
        self.assertEqual(valid.status_code, 200)
        self.assertTrue(valid.json()["success"])

    def test_unauthenticated_response_keeps_detail_key(self):
        response = APIClient().post("/api/care-requests/detail/",
                                    {"request_id": 1}, format="json")
        self.assertEqual(response.status_code, 401)
        self.assertIn("detail", response.json())

    def test_address_in_use_cannot_be_deleted(self):
        customer = User.objects.get(email="customer1@example.com")
        request = CareRequest.objects.filter(customer=customer).first()
        response = self.client_for(customer.email).post(
            "/api/customers/address/delete/",
            {"address_id": request.address_id}, format="json")
        self.assertEqual(response.status_code, 400)
        self.assertEqual(
            response.json()["message"],
            "This address is used in a booking and cannot be deleted.")
