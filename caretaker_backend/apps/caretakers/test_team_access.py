"""A caretaker admin works only with the records of their own team."""
from datetime import timedelta
from io import StringIO

from django.core.files.base import ContentFile
from django.core.management import call_command
from django.test import TestCase
from django.utils import timezone
from rest_framework.test import APIClient

from apps.accounts.models import User
from apps.assignments.models import Assignment
from apps.care_requests.models import CareRequest
from apps.documents.models import Document
from apps.payments.models import Payment
from apps.caretakers.models import CaretakerProfile
from apps.subscriptions.models import CustomerSubscription, SubscriptionPlan


class TeamAccessTests(TestCase):
    @classmethod
    def setUpTestData(cls):
        # Seeded: caretaker N belongs to caretaker admin N.
        call_command("seed_dummy_data", stdout=StringIO())

        def user(name):
            return User.objects.get(email=f"{name}@example.com")

        cls.admin1, cls.admin2 = user("cadmin1"), user("cadmin2")
        cls.superadmin = user("superadmin")
        cls.caretaker1, cls.caretaker2 = user("caretaker1"), user("caretaker2")
        cls.request1 = cls.new_request("customer1", cls.admin1)
        cls.request2 = cls.new_request("customer2", cls.admin2)
        cls.job1 = Assignment.objects.create(
            care_request=cls.request1, caretaker=cls.caretaker1, assigned_by=cls.admin1)
        cls.job2 = Assignment.objects.create(
            care_request=cls.request2, caretaker=cls.caretaker2, assigned_by=cls.admin2)
        cls.payment1 = cls.new_payment(cls.request1, cls.admin1, "T-1")
        cls.payment2 = cls.new_payment(cls.request2, cls.admin2, "T-2")

    @staticmethod
    def new_request(customer, admin):
        base = CareRequest.objects.filter(customer__email=f"{customer}@example.com").first()
        return CareRequest.objects.create(
            customer=base.customer, patient=base.patient, service=base.service,
            address=base.address, duration_days=1, status="ASSIGNED", handled_by=admin,
            preferred_date=timezone.localdate() + timedelta(days=40))

    @staticmethod
    def new_payment(care_request, admin, transaction_id, status="PENDING"):
        return Payment.objects.create(
            customer=care_request.customer, care_request=care_request, paid_to=admin,
            amount=500, payment_method="UPI", status=status,
            transaction_id=transaction_id, utr_number=f"UTR{transaction_id[-1]}00000")

    def as_user(self, user):
        client = APIClient()
        client.force_authenticate(user)
        return client

    def post(self, user, path, **data):
        return self.as_user(user).post(f"/api/{path}/", data, format="json")

    def ids(self, response):
        self.assertEqual(response.status_code, 200, response.data)
        return {row["id"] for row in response.data["data"]}

    # ---------- payments ----------
    def test_payment_lists(self):
        for path, data in (("payments/all-list", {}),
                           ("payments/filter-status", {"status": "PENDING"})):
            own = self.ids(self.post(self.admin1, path, **data))
            self.assertIn(self.payment1.id, own, path)
            self.assertNotIn(self.payment2.id, own, path)
            everything = self.ids(self.post(self.superadmin, path, **data))
            self.assertLessEqual({self.payment1.id, self.payment2.id}, everything, path)
        # MySQL without time zone tables finds nothing by date, so only what
        # must not be there is checked.
        by_date = self.ids(self.post(self.admin1, "payments/filter-date",
                                     payment_date=str(timezone.localdate())))
        self.assertNotIn(self.payment2.id, by_date)

    def test_payment_of_another_team(self):
        done = self.new_payment(self.request2, self.admin2, "T-3", status="SUCCESS")
        for path, data in (
                ("detail", {"payment_id": self.payment2.id}),
                ("verify", {"payment_id": self.payment2.id, "status": "SUCCESS"}),
                ("update", {"payment_id": self.payment2.id, "notes": "x"}),
                ("delete", {"payment_id": self.payment2.id}),
                ("refund", {"payment_id": done.id, "refund_reason": "x"})):
            response = self.post(self.admin1, f"payments/{path}", **data)
            self.assertEqual(response.status_code, 403 if path == "verify" else 404, path)
        self.payment2.refresh_from_db()
        done.refresh_from_db()
        self.assertEqual((self.payment2.status, self.payment2.is_active), ("PENDING", True))
        self.assertEqual(done.status, "SUCCESS")

    def test_own_payment_still_works(self):
        for path, data in (("detail", {}), ("update", {"notes": "checked"}),
                           ("verify", {"status": "SUCCESS"}),
                           ("refund", {"refund_reason": "cancelled"})):
            response = self.post(self.admin1, f"payments/{path}",
                                 payment_id=self.payment1.id, **data)
            self.assertEqual(response.status_code, 200, path)

    def test_subscription_payment_belongs_to_the_super_admin(self):
        plan = SubscriptionPlan.objects.first()
        subscription = CustomerSubscription.objects.create(
            customer=self.request1.customer, plan=plan, status="PENDING",
            start_date=timezone.localdate(), end_date=timezone.localdate())
        payment = Payment.objects.create(
            customer=self.request1.customer, subscription=subscription, amount=100,
            status="PENDING", transaction_id="T-SUB")
        data = {"payment_id": payment.id, "status": "SUCCESS", "verification_reference": "R1"}
        self.assertEqual(self.post(self.admin1, "payments/verify", **data).status_code, 403)
        self.assertEqual(self.post(self.superadmin, "payments/verify", **data).status_code, 200)

    def test_overview(self):
        rows = self.post(self.admin1, "payments/overview").data["payments"]
        self.assertIn(self.payment1.id, {r["id"] for r in rows})
        self.assertNotIn(self.payment2.id, {r["id"] for r in rows})

    def test_team_query_count_does_not_grow_with_rows(self):
        extra = User.objects.create_user(
            email="extra-caretaker@example.com", password="x",
            role="CARETAKER", first_name="Extra")
        CaretakerProfile.objects.create(
            user=extra, employee_code="EXTRA-TEAM", created_by=self.admin1)
        with self.assertNumQueries(6):
            response = self.as_user(self.admin1).post(
                "/api/caretakers/team/", {}, format="json")
        self.assertEqual(response.status_code, 200)

    # ---------- assignments ----------
    def test_assignment_lists(self):
        for path, data in (
                ("all-list", {}), ("filter-status", {"status": "ASSIGNED"}),
                ("filter-caretaker", {"caretaker_id": self.caretaker2.id})):
            own = self.ids(self.post(self.admin1, f"assignments/{path}", **data))
            self.assertNotIn(self.job2.id, own, path)
            everything = self.ids(self.post(self.superadmin, f"assignments/{path}", **data))
            self.assertIn(self.job2.id, everything, path)
        self.assertIn(self.job1.id, self.ids(self.post(self.admin1, "assignments/all-list")))

    def test_assignment_of_another_team(self):
        for path, data in (("detail", {}), ("update", {"admin_notes": "x"}), ("delete", {})):
            response = self.post(self.admin1, f"assignments/{path}",
                                 assignment_id=self.job2.id, **data)
            self.assertEqual(response.status_code, 404, path)
        self.job2.refresh_from_db()
        self.assertTrue(self.job2.is_active)

    def test_job_cannot_move_to_another_team(self):
        for data in ({"caretaker": self.caretaker2.id}, {"care_request": self.request2.id}):
            response = self.post(self.admin1, "assignments/update",
                                 assignment_id=self.job1.id, **data)
            self.assertEqual(response.status_code, 403, data)
        self.job1.refresh_from_db()
        self.assertEqual(self.job1.caretaker_id, self.caretaker1.id)

    def test_own_assignment_still_works(self):
        for path, data in (("detail", {}), ("update", {"admin_notes": "Bring gloves"}),
                           ("update", {"caretaker": self.caretaker1.id}), ("delete", {})):
            response = self.post(self.admin1, f"assignments/{path}",
                                 assignment_id=self.job1.id, **data)
            self.assertEqual(response.status_code, 200, path)

    # ---------- documents ----------
    def new_document(self, user):
        return Document.objects.create(
            user=user, uploaded_by=user, document_type="AADHAAR",
            document_file=ContentFile(b"%PDF-1.4", name="id.pdf"))

    def test_documents(self):
        own, other = self.new_document(self.caretaker1), self.new_document(self.caretaker2)
        mine = self.new_document(self.admin1)
        client = self.as_user(self.admin1)

        def calls(document):
            body = {"document_id": document.id}
            return {
                "detail": client.get("/api/documents/detail/", body),
                "update": client.patch("/api/documents/update/", body, format="json"),
                "reject": client.post("/api/documents/reject/", {
                    **body, "admin_remarks": "Not clear"}, format="json"),
                "approve": client.post("/api/documents/approve/", body, format="json"),
                "delete": client.delete("/api/documents/delete/", body, format="json"),
            }

        listed = [client.get("/api/documents/filter-type/", {"document_type": "AADHAAR"}),
                  client.get("/api/documents/filter-status/", {"status": "PENDING"})]
        for response in listed:
            self.assertIn(own.id, self.ids(response))
            self.assertNotIn(other.id, self.ids(response))
        self.assertEqual({k: r.status_code for k, r in calls(other).items()},
                         dict.fromkeys(["detail", "update", "reject", "approve", "delete"], 404))
        self.assertEqual({k: r.status_code for k, r in calls(own).items()},
                         dict.fromkeys(["detail", "update", "reject", "approve", "delete"], 200))
        # Their own document: open it, but not approve it themselves.
        codes = {k: r.status_code for k, r in calls(mine).items()}
        self.assertEqual((codes["detail"], codes["approve"]), (200, 404))

    def test_document_stays_with_its_owner(self):
        document = self.new_document(self.caretaker1)
        response = self.as_user(self.caretaker1).patch(
            "/api/documents/update/",
            {"document_id": document.id, "user": self.caretaker2.id}, format="json")
        self.assertEqual(response.status_code, 200)
        document.refresh_from_db()
        self.assertEqual(document.user_id, self.caretaker1.id)
