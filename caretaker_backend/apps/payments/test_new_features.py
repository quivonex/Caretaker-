"""End-to-end API checks for center bookings, masked contact, customer
accept/reject, UPI payments, commission, instruments and attendance."""
from datetime import date, timedelta
from decimal import Decimal
from io import StringIO

from django.core.management import call_command
from django.test import TestCase
from rest_framework.test import APIClient

from apps.accounts.models import User


class NewFeatureFlowTests(TestCase):
    @classmethod
    def setUpTestData(cls):
        call_command("seed_dummy_data", stdout=StringIO())

    def client_for(self, handle):
        client = APIClient()
        client.force_authenticate(User.objects.get(email=f"{handle}@example.com"))
        return client

    def test_center_booking_full_flow(self):
        customer = self.client_for("customer1")
        center = customer.get("/api/centers/list/").json()["data"][0]
        self.assertTrue(center["facilities"])
        patient = User.objects.get(email="customer1@example.com").patients.first()
        from apps.services.models import CareService
        res = customer.post("/api/care-requests/create/", {
            "patient": patient.id, "service": CareService.objects.first().id,
<<<<<<< HEAD
            "preferred_date": str(date.today() + timedelta(days=1)), "duration_days": 10,
=======
            # Far ahead, so the team's caretaker is not busy with seeded jobs.
            "preferred_date": str(date.today() + timedelta(days=120)), "duration_days": 10,
>>>>>>> 1497d10 (updated code 231226)
            "care_basis": "WEEKLY", "time_from": "08:00:00", "time_to": "20:00:00",
            "care_location": "CENTER", "care_center": center["id"],
            "accommodation_by": "CARETAKER_ADMIN", "meals_by": "CARETAKER_ADMIN",
        }, format="json")
        self.assertEqual(res.status_code, 201, res.content)
        data = res.json()["data"]
        cr_id = data["id"]
        self.assertEqual(data["estimated_amount"], "15000.00")   # 1500 x 10 days
        self.assertEqual(data["payment_status"], "UNPAID")
        self.assertEqual(data["doctor_name"], patient.doctor_name)
        owner = User.objects.get(id=center["owner"])

        # Only the center's admin can accept it.
        other = self.client_for("cadmin3")
        self.assertEqual(other.post("/api/care-requests/admin-accept/",
                                    {"request_id": cr_id}).status_code, 409)
        admin = APIClient()
        admin.force_authenticate(owner)
        self.assertEqual(admin.post("/api/care-requests/admin-accept/",
                                    {"request_id": cr_id}).status_code, 200)
        caretaker_user = User.objects.get(caretaker_profile__created_by=owner)
        res = admin.post("/api/assignments/create/",
                         {"care_request": cr_id, "caretaker": caretaker_user.id})
        self.assertEqual(res.status_code, 201, res.content)
        assignment_id = res.json()["data"]["id"]

        # Caretaker sees a masked phone until they accept.
        caretaker = APIClient()
        caretaker.force_authenticate(caretaker_user)
        job = [j for j in caretaker.post("/api/assignments/my-list/").json()["data"]
               if j["id"] == assignment_id][0]
        self.assertFalse(job["contact_visible"])
        self.assertTrue(job["customer_phone"].startswith("90"))
        self.assertIn("*", job["customer_phone"])
        self.assertEqual(job["care_basis"], "WEEKLY")
        res = caretaker.post("/api/assignments/accept/", {"assignment_id": assignment_id})
        self.assertEqual(res.status_code, 200)
        self.assertTrue(res.json()["data"]["contact_visible"])
        self.assertNotIn("*", res.json()["data"]["customer_phone"])

        # Customer sees the caretaker and accepts.
        detail = customer.post("/api/care-requests/detail/", {"request_id": cr_id}).json()["data"]
        card = detail["caretakers"][0]
        self.assertEqual(card["customer_decision"], "PENDING")
        self.assertIn("experience_years", card)
        res = customer.post("/api/care-requests/customer-response/", {
            "request_id": cr_id, "caretaker_id": caretaker_user.id, "decision": "ACCEPT"})
        self.assertEqual(res.status_code, 200, res.content)

        # Customer pays the admin by UPI.
        payee = customer.get(f"/api/payments/payee/?care_request_id={cr_id}").json()["data"]
        self.assertTrue(payee["upi_id"])
        self.assertTrue(payee["upi_link"].startswith("upi://pay?"))
        self.assertEqual(payee["amount_due_now"], "15000.00")
        # Razorpay is refused for care.
        from django.test import override_settings
        with override_settings(RAZORPAY_KEY_ID="k", RAZORPAY_KEY_SECRET="s"):
            res = customer.post("/api/payments/razorpay/create-order/",
                                {"care_request_id": cr_id})
        self.assertEqual(res.status_code, 400)
        res = customer.post("/api/payments/upi/submit/", {
            "care_request": cr_id, "amount": "5000", "utr_number": "UTR12345678"})
        self.assertEqual(res.status_code, 201, res.content)
        payment_id = res.json()["data"]["id"]
        detail = customer.post("/api/care-requests/detail/", {"request_id": cr_id}).json()["data"]
        self.assertEqual(detail["payment_status"], "PENDING_VERIFICATION")

        # Another admin cannot confirm it; the owner can -> commission 2%.
        self.assertEqual(other.post("/api/payments/verify/", {
            "payment_id": payment_id, "status": "SUCCESS"}).status_code, 403)
        res = admin.post("/api/payments/verify/", {"payment_id": payment_id, "status": "SUCCESS"})
        self.assertEqual(res.status_code, 200, res.content)
        due = admin.get("/api/payments/commission/due/?status=DUE").json()
        row = [c for c in due["data"] if c["payment"] == payment_id][0]
        self.assertEqual(row["amount"], "100.00")
        self.assertEqual(row["source"], "CARE")
        detail = customer.post("/api/care-requests/detail/", {"request_id": cr_id}).json()["data"]
        self.assertEqual(detail["payment_status"], "PARTIALLY_PAID")

        # Weekly attendance sheet.
        res = caretaker.get(f"/api/attendance/by-assignment/?assignment_id={assignment_id}")
        self.assertEqual(res.status_code, 200)

    def test_customer_rejects_caretaker(self):
        from apps.assignments.models import Assignment
        from apps.care_requests.models import CareRequest
        cr = CareRequest.objects.filter(customer__email="customer3@example.com",
                                        status="PENDING").first()
<<<<<<< HEAD
=======
        # Move it after the caretaker's seeded jobs so they are free.
        cr.preferred_date = date.today() + timedelta(days=120)
        cr.save(update_fields=["preferred_date"])
>>>>>>> 1497d10 (updated code 231226)
        admin = self.client_for("cadmin3")
        admin.post("/api/care-requests/admin-accept/", {"request_id": cr.id})
        caretaker = User.objects.get(email="caretaker3@example.com")
        admin.post("/api/assignments/create/", {"care_request": cr.id, "caretaker": caretaker.id})
        customer = self.client_for("customer3")
        res = customer.post("/api/care-requests/customer-response/", {
            "request_id": cr.id, "caretaker_id": caretaker.id, "decision": "REJECT"})
        self.assertEqual(res.status_code, 400)   # reason needed
        res = customer.post("/api/care-requests/customer-response/", {
            "request_id": cr.id, "caretaker_id": caretaker.id, "decision": "REJECT",
            "reason": "Want a female caretaker"})
        self.assertEqual(res.status_code, 200, res.content)
        cr.refresh_from_db()
        self.assertEqual(cr.status, "APPROVED")
        self.assertEqual(Assignment.objects.get(care_request=cr).status, "CUSTOMER_REJECTED")

    def test_commission_settings(self):
        sa = self.client_for("superadmin")
        res = sa.post("/api/payments/commission/settings/update/",
                      {"equipment_rent_commission_percent": "5"})
        self.assertEqual(res.status_code, 200)
        self.assertEqual(self.client_for("cadmin1").post(
            "/api/payments/commission/settings/update/",
            {"care_commission_percent": "1"}).status_code, 403)
        self.assertEqual(sa.post("/api/payments/commission/settings/update/",
                                 {"care_commission_percent": "150"}).status_code, 400)
        res = sa.get("/api/payments/commission/all/")
        self.assertEqual(res.json()["summary"]["due_count"], 2)

    def test_instrument_rent_flow(self):
        from apps.equipment.models import EquipmentItem
        admin_user = User.objects.get(email="cadmin2@example.com")
        item = EquipmentItem.objects.get(owner=admin_user, name="Oxygen Concentrator")
        customer = self.client_for("customer2")
        listing = customer.get("/api/equipment/items/list/?mode=RENT").json()["data"]
        self.assertFalse(any(i["mode"] == "SELL" for i in listing))
        res = customer.post("/api/equipment/create/", {
            "item": item.id, "request_type": "RENT", "quantity": 1, "duration_days": 45,
            "required_from": str(date.today())}, format="json")
        self.assertEqual(res.status_code, 201, res.content)
        eq = res.json()["data"]
        self.assertEqual(eq["total_amount"], "9000.00")  # 4500 x 2 months
        self.assertEqual(eq["rent_basis"], "MONTHLY")
        res = customer.post("/api/equipment/create/", {
            "item": item.id, "request_type": "RENT", "quantity": 5,
            "required_from": str(date.today())}, format="json")
        self.assertEqual(res.status_code, 400)   # only 2 in stock
        admin = self.client_for("cadmin2")
        res = admin.post("/api/equipment/update-status/", {
            "equipment_request_id": eq["id"], "status": "APPROVED"})
        self.assertEqual(res.status_code, 200, res.content)
        res = customer.post("/api/payments/upi/submit/", {
            "equipment_request": eq["id"], "utr_number": "UTR99887766"})
        self.assertEqual(res.status_code, 201, res.content)
        self.assertEqual(res.json()["data"]["amount"], "9000.00")
        admin.post("/api/payments/verify/", {"payment_id": res.json()["data"]["id"],
                                             "status": "SUCCESS"})
        from apps.payments.models import Commission
        c = Commission.objects.get(equipment_request_id=eq["id"])
        self.assertEqual((c.source, c.amount), ("EQUIPMENT_RENT", Decimal("180.00")))

    def test_caretaker_profile_rules_and_filters(self):
        from apps.caretakers.models import CaretakerProfile
        caretaker = self.client_for("caretaker1")
        res = caretaker.post("/api/caretakers/my-profile/update/",
                             {"date_of_birth": "1970-01-01"})
        self.assertEqual(res.status_code, 400)   # older than 45
        res = caretaker.post("/api/caretakers/my-profile/update/",
                             {"aadhaar_number": "1234 5678 9012", "is_addicted": False})
        self.assertEqual(res.status_code, 200, res.content)
        self.assertEqual(res.json()["data"]["aadhaar_number"], "123456789012")
        customer = self.client_for("customer1")
        rows = customer.get("/api/caretakers/list/?gender=FEMALE&max_age=45").json()["data"]
        self.assertTrue(rows)
        self.assertTrue(all(r["gender"] == "FEMALE" for r in rows))
        self.assertTrue(rows[0]["aadhaar_number"].startswith("XXXX"))
        self.assertIsNone(rows[0]["bank_account_number"])
        self.assertEqual(len(customer.get("/api/caretakers/list/?is_addicted=true").json()["data"]),
                         CaretakerProfile.objects.filter(is_addicted=True).count())

    def test_center_save(self):
        admin = self.client_for("cadmin4")
        res = admin.post("/api/centers/save/", {
            "has_center": "true", "name": "Nagpur Seva Kendra", "daily_rate": "1200",
            "facilities": '["AC room", {"name": "Physio", "rate": "200", "unit": "DAY"}]',
            "upi_id": "seva@okaxis"})
        self.assertEqual(res.status_code, 200, res.content)
        self.assertEqual(len(res.json()["data"]["facilities"]), 2)
        res = admin.post("/api/centers/save/", {"has_center": "true", "name": "",
                                                "daily_rate": ""})
        self.assertEqual(res.status_code, 400)

    def test_new_read_endpoints_accept_post_json(self):
        customer = self.client_for("customer1")
        center_id = customer.post("/api/centers/list/", {}, format="json").json()["data"][0]["id"]
        self.assertEqual(customer.post("/api/centers/detail/", {"center_id": center_id},
                                       format="json").status_code, 200)
        self.assertEqual(customer.post("/api/equipment/items/list/", {"mode": "SELL"},
                                       format="json").status_code, 200)
        self.assertEqual(customer.post("/api/caretakers/list/", {"gender": "FEMALE"},
                                       format="json").status_code, 200)
        admin = self.client_for("cadmin1")
        for url in ("/api/centers/my/", "/api/payments/commission/settings/",
                    "/api/payments/commission/due/", "/api/payments/received/"):
            self.assertEqual(admin.post(url, {}, format="json").status_code, 200, url)
        from apps.assignments.models import Assignment
        a = Assignment.objects.filter(caretaker__email="caretaker1@example.com").first()
        self.assertEqual(self.client_for("caretaker1").post(
            "/api/attendance/by-assignment/", {"assignment_id": a.id},
            format="json").status_code, 200)
        cr = a.care_request
        self.assertEqual(customer.post("/api/payments/payee/", {"care_request_id": cr.id},
                                       format="json").status_code, 200)
