from io import StringIO

from django.core.management import call_command
from django.core.management.base import CommandError
from django.test import TestCase
from rest_framework.test import APIClient

from apps.accounts.models import User


class SeedDummyDataTests(TestCase):
    def seed(self, *args):
        out = StringIO()
        call_command("seed_dummy_data", *args, stdout=out)
        return out.getvalue()

    def test_creates_5_users_per_role_with_same_password(self):
        out = self.seed()
        self.assertIn("customer5@example.com", out)
        for role in ("CARETAKER_ADMIN", "CARETAKER", "CUSTOMER"):
            users = User.objects.filter(role=role, email__endswith="@example.com")
            self.assertEqual(users.count(), 5, role)
            for user in users:
                self.assertTrue(user.check_password("Dummy@123"))
                self.assertTrue(user.is_verified)
        self.assertTrue(User.objects.get(email="superadmin@example.com").is_superuser)

    def test_linked_records(self):
        from apps.caretakers.models import CaretakerPayout, CaretakerProfile
        from apps.care_requests.models import CareRequest
        from apps.invoices.models import Invoice
        from apps.ratings.models import Rating
        self.seed()
        self.assertEqual(CaretakerProfile.objects.filter(
            created_by__email="cadmin1@example.com").count(), 1)
        self.assertEqual(CareRequest.objects.count(), 17)
        self.assertEqual(sorted(set(CareRequest.objects.values_list("status", flat=True))),
                         ["APPROVED", "COMPLETED", "IN_PROGRESS", "PENDING"])
        self.assertEqual(Invoice.objects.count(), 8)          # made by the payment signal
        self.assertEqual(CaretakerPayout.objects.count(), 5)  # made by the assignment signal
        self.assertEqual(CaretakerPayout.objects.filter(status="PAID").count(), 3)
        self.assertEqual(Rating.objects.count(), 5)

    def test_centers_items_and_commission(self):
        from apps.centers.models import CareCenter
        from apps.equipment.models import EquipmentItem
        from apps.payments.models import Commission
        self.seed()
        self.assertEqual(CareCenter.objects.filter(has_center=True).count(), 2)
        self.assertEqual(EquipmentItem.objects.count(), 15)
        # center bookings (2) + instrument sale (1), 2% each
        self.assertEqual(Commission.objects.count(), 3)
        self.assertEqual(Commission.objects.filter(status="PAID").count(), 1)
        sale = Commission.objects.get(source="EQUIPMENT_SELL")
        self.assertEqual(str(sale.amount), "36.00")

    def test_refuses_twice_then_reset_and_delete(self):
        self.seed()
        with self.assertRaises(CommandError):
            self.seed()
        self.seed("--reset")
        self.assertEqual(User.objects.filter(email__endswith="@example.com").count(), 16)
        self.seed("--delete")
        self.assertFalse(User.objects.filter(email__endswith="@example.com").exists())

    def test_login_works(self):
        self.seed()
        res = APIClient().post("/api/accounts/login/",
                               {"email": "caretaker1@example.com", "password": "Dummy@123"},
                               format="json")
        self.assertEqual(res.status_code, 200)
        self.assertEqual(res.json()["data"]["user"]["role"], "CARETAKER")
