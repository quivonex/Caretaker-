"""No past dates; send one request to several caretakers; nearest first;
caretakers busy at the same date / time cannot be picked."""
from datetime import date, time, timedelta
from io import StringIO

from django.core.management import call_command
from django.test import TestCase
from django.utils import timezone
from rest_framework.test import APIClient

from apps.accounts.models import User
from apps.assignments.models import Assignment
from apps.care_requests.models import CareRequest
from apps.care_requests.scheduling import requests_overlap
from apps.caretakers.models import CaretakerProfile


class ScheduleRuleTests(TestCase):
    @classmethod
    def setUpTestData(cls):
        call_command("seed_dummy_data", stdout=StringIO())

    def client_for(self, user):
        client = APIClient()
        client.force_authenticate(user)
        return client

    def new_request(self, start, days=3, frm=time(9), to=time(18), **extra):
        base = CareRequest.objects.filter(customer__email="customer1@example.com").first()
        values = dict(
            customer=base.customer, patient=base.patient, service=base.service,
            address=base.address, preferred_date=start, preferred_time=frm,
            time_from=frm, time_to=to, duration_days=days, status="APPROVED")
        values.update(extra)
        return CareRequest.objects.create(**values)

    # ---------- customer request ----------
    def test_customer_cannot_book_the_past(self):
        cr = CareRequest.objects.filter(customer__email="customer1@example.com").first()
        customer = self.client_for(cr.customer)
        body = {"patient": cr.patient_id, "service": cr.service_id,
                "duration_days": 1, "care_basis": "DAILY", "care_location": "HOME"}
        res = customer.post("/api/care-requests/create/", {
            **body, "preferred_date": str(date.today() - timedelta(days=1))}, format="json")
        self.assertEqual(res.status_code, 400, res.content)
        self.assertIn("preferred_date", res.json()["errors"])

        now = timezone.localtime()
        if now.hour >= 1:  # an earlier time today exists
            res = customer.post("/api/care-requests/create/", {
                **body, "preferred_date": str(now.date()),
                "time_from": "00:00:00", "time_to": "00:30:00"}, format="json")
            self.assertEqual(res.status_code, 400, res.content)
            self.assertIn("time_from", res.json()["errors"])

        res = customer.post("/api/care-requests/create/", {
            **body, "preferred_date": str(date.today() + timedelta(days=1)),
            "time_from": "09:00:00", "time_to": "11:00:00"}, format="json")
        self.assertEqual(res.status_code, 201, res.content)

    # ---------- caretaker time slots ----------
    def test_slot_date_not_in_past(self):
        caretaker = User.objects.filter(role="CARETAKER").first()
        client = self.client_for(caretaker)
        res = client.post("/api/availability/create/", {
            "slot_date": str(date.today() - timedelta(days=1)),
            "start_time": "09:00", "end_time": "10:00"})
        self.assertEqual(res.status_code, 400, res.content)
        self.assertIn("slot_date", res.json()["errors"])

        day = date.today() + timedelta(days=2)
        res = client.post("/api/availability/create/", {
            "slot_date": str(day), "start_time": "09:00", "end_time": "10:00"})
        self.assertEqual(res.status_code, 201, res.content)
        self.assertEqual(res.json()["data"]["day"], day.strftime("%A").upper())

        # Old weekly slots (day only) still work.
        res = client.post("/api/availability/create/", {
            "day": "MONDAY", "start_time": "07:00", "end_time": "08:00"})
        self.assertEqual(res.status_code, 201, res.content)

    # ---------- overlap rule ----------
    def test_overlap_rule(self):
        d = date.today() + timedelta(days=50)
        a = CareRequest(preferred_date=d, duration_days=3, time_from=time(9), time_to=time(13))
        self.assertTrue(requests_overlap(a, CareRequest(
            preferred_date=d + timedelta(days=2), duration_days=1,
            time_from=time(12), time_to=time(15))))
        self.assertFalse(requests_overlap(a, CareRequest(
            preferred_date=d + timedelta(days=1), duration_days=1,
            time_from=time(14), time_to=time(18))))
        self.assertFalse(requests_overlap(a, CareRequest(
            preferred_date=d + timedelta(days=3), duration_days=2,
            time_from=time(9), time_to=time(13))))
        # Night shift 22:00-06:00 on the day before reaches 09:00? no.
        self.assertFalse(requests_overlap(a, CareRequest(
            preferred_date=d - timedelta(days=1), duration_days=1,
            time_from=time(22), time_to=time(6))))
        # ...but 22:00-10:00 does.
        self.assertTrue(requests_overlap(a, CareRequest(
            preferred_date=d - timedelta(days=1), duration_days=1,
            time_from=time(22), time_to=time(10))))

    # ---------- caretaker admin: list, multi assign ----------
    def test_candidates_and_multi_assign(self):
        admin = User.objects.get(email="cadmin1@example.com")
        team = list(CaretakerProfile.objects.filter(created_by=admin, is_active=True)
                    .select_related("user"))
        if len(team) < 3:
            for i in range(3 - len(team)):
                u = User.objects.create_user(
                    email=f"extra{i}@example.com", password="x", role="CARETAKER",
                    first_name="Extra", last_name=str(i))
                team.append(CaretakerProfile.objects.create(
                    user=u, employee_code=f"EXTRA{i}", created_by=admin))
        near, mid, busy = team[:3]
        CaretakerProfile.objects.filter(
            id__in=[near.id, mid.id, busy.id]
        ).update(verification_status="VERIFIED")
        start = date.today() + timedelta(days=200)
        cr = self.new_request(start, handled_by=admin)
        cr.address.pincode = "411001"
        cr.address.save()
        CaretakerProfile.objects.filter(id=near.id).update(pincode="411001", village=None)
        CaretakerProfile.objects.filter(id=mid.id).update(pincode="411030", village=None)
        CaretakerProfile.objects.filter(id=busy.id).update(pincode="411002", village=None)

        # `busy` already accepted another job at the same time.
        other = self.new_request(start + timedelta(days=1), days=1,
                                 frm=time(10), to=time(12), status="IN_PROGRESS")
        Assignment.objects.create(care_request=other, caretaker=busy.user,
                                  status="ACCEPTED", assigned_by=admin)

        client = self.client_for(admin)
        res = client.post("/api/assignments/caretaker-candidates/", {"care_request": cr.id})
        self.assertEqual(res.status_code, 200, res.content)
        rows = res.json()["data"]["caretakers"]
        ids = [r["caretaker_id"] for r in rows]
        self.assertLess(ids.index(near.user_id), ids.index(busy.user_id))
        self.assertLess(ids.index(busy.user_id), ids.index(mid.user_id))
        row = {r["caretaker_id"]: r for r in rows}
        self.assertTrue(row[busy.user_id]["busy"])
        self.assertFalse(row[busy.user_id]["selectable"])
        self.assertTrue(row[near.user_id]["selectable"])

        # Busy caretaker is refused.
        res = client.post("/api/assignments/create/", {
            "care_request": cr.id, "caretakers": [near.user_id, busy.user_id]}, format="json")
        self.assertEqual(res.status_code, 400, res.content)
        self.assertEqual(res.json()["busy_caretakers"], [busy.user_id])

        # Two at once.
        res = client.post("/api/assignments/create/", {
            "care_request": cr.id, "caretakers": [near.user_id, mid.user_id]}, format="json")
        self.assertEqual(res.status_code, 201, res.content)
        self.assertEqual(res.json()["count"], 2)
        self.assertEqual(Assignment.objects.filter(
            care_request=cr, status="ASSIGNED").count(), 2)

        # They now show as already assigned.
        rows = client.post("/api/assignments/caretaker-candidates/",
                           {"care_request": cr.id}).json()["data"]["caretakers"]
        self.assertFalse({r["caretaker_id"]: r for r in rows}[near.user_id]["selectable"])

        # First to accept wins, the other one sees "taken".
        a1 = Assignment.objects.get(care_request=cr, caretaker=near.user)
        res = self.client_for(near.user).post("/api/assignments/accept/", {"assignment_id": a1.id})
        self.assertEqual(res.status_code, 200, res.content)
        self.assertEqual(Assignment.objects.get(care_request=cr, caretaker=mid.user).status, "TAKEN")

    def test_cannot_assign_past_request(self):
        admin = User.objects.get(email="cadmin1@example.com")
        caretaker = CaretakerProfile.objects.filter(created_by=admin).first()
        cr = self.new_request(date.today() - timedelta(days=2), handled_by=admin)
        res = self.client_for(admin).post("/api/assignments/create/", {
            "care_request": cr.id, "caretaker": caretaker.user_id})
        self.assertEqual(res.status_code, 400, res.content)
        self.assertIn("past", res.json()["message"])
