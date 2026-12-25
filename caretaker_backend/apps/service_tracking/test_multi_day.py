"""A booking of several days: one check-in, service and check-out per day,
and one payout on the last day."""
from datetime import timedelta
from io import BytesIO, StringIO

from django.core.files.uploadedfile import SimpleUploadedFile
from django.core.management import call_command
from django.test import TestCase
from django.utils import timezone
from PIL import Image
from rest_framework.test import APIClient

from apps.accounts.models import User
from apps.assignments.models import Assignment
from apps.attendance.models import Attendance
from apps.care_requests.models import CareRequest
from apps.caretakers.models import CaretakerPayout
from apps.service_tracking.models import ServiceTracking


class MultiDayJobTests(TestCase):
    @classmethod
    def setUpTestData(cls):
        call_command("seed_dummy_data", stdout=StringIO())
        cls.caretaker = User.objects.get(email="caretaker1@example.com")

    def setUp(self):
        self.client = APIClient()
        self.client.force_authenticate(self.caretaker)

    def new_job(self, days, start_in=0):
        base = CareRequest.objects.filter(customer__email="customer1@example.com").first()
        care_request = CareRequest.objects.create(
            customer=base.customer, patient=base.patient, service=base.service,
            address=base.address, duration_days=days, status="ASSIGNED",
            preferred_date=timezone.localdate() + timedelta(days=start_in))
        return Assignment.objects.create(
            care_request=care_request, caretaker=self.caretaker, status="ACCEPTED")

    def check_in(self, job):
        photo = BytesIO()
        Image.new("RGB", (8, 8)).save(photo, "JPEG")
        response = self.client.post("/api/attendance/check-in/", {
            "assignment": job.id, "check_in_latitude": "18.52", "check_in_longitude": "73.85",
            "check_in_photo": SimpleUploadedFile("p.jpg", photo.getvalue(), "image/jpeg")})
        self.assertEqual(response.status_code, 201, response.data)
        return response.data["data"]["id"]

    def start(self, job):
        return self.client.post("/api/service-tracking/start/",
                                {"assignment_id": job.id}, format="json")

    def complete(self, tracking_id):
        return self.client.post("/api/service-tracking/complete/",
                                {"tracking_id": tracking_id}, format="json")

    def next_day(self, job):
        """Moves everything of the job one day back, as if a day has passed."""
        day = timedelta(days=1)
        job.care_request.preferred_date -= day
        job.care_request.save()
        for row in ServiceTracking.objects.filter(assignment=job).order_by("service_date"):
            row.service_date -= day
            row.save()
        for row in Attendance.objects.filter(assignment=job).order_by("attendance_date"):
            row.attendance_date -= day
            row.save()

    def states(self, job):
        job.refresh_from_db()
        return (job.status, CareRequest.objects.get(id=job.care_request_id).status,
                CaretakerPayout.objects.filter(assignment=job).count())

    def test_three_days(self):
        job = self.new_job(days=3)
        for day in (1, 2, 3):
            attendance_id = self.check_in(job)
            started = self.start(job)
            self.assertEqual(started.status_code, 201, started.data)
            done = self.complete(started.data["data"]["id"])
            self.assertEqual(done.status_code, 200, done.data)
            self.assertIsNotNone(Attendance.objects.get(id=attendance_id).check_out)
            self.assertEqual(done.data["data"]["job_completed"], day == 3)
            self.assertEqual(self.states(job), (
                "COMPLETED", "COMPLETED", 1) if day == 3 else ("ACCEPTED", "ASSIGNED", 0))
            if day < 3:
                again = self.start(job)
                self.assertEqual(again.status_code, 400)
                self.assertIn("already exists for today", again.data["message"])
                self.next_day(job)
        self.assertEqual(ServiceTracking.objects.filter(assignment=job).count(), 3)

    def test_one_day_job_completes_at_once(self):
        job = self.new_job(days=1)
        self.check_in(job)
        done = self.complete(self.start(job).data["data"]["id"])
        self.assertEqual(done.data["data"]["assignment_status"], "COMPLETED")
        self.assertEqual(self.states(job), ("COMPLETED", "COMPLETED", 1))

    def test_forgotten_day_has_to_be_closed_first(self):
        job = self.new_job(days=3)
        self.check_in(job)
        yesterday = self.start(job).data["data"]["id"]
        self.next_day(job)
        self.check_in(job)
        blocked = self.start(job)
        self.assertEqual(blocked.status_code, 400)
        self.assertEqual(blocked.data["data"]["id"], yesterday)
        self.assertEqual(self.complete(yesterday).status_code, 200)
        self.assertEqual(self.start(job).status_code, 201)

    def test_check_out_only_waits_for_the_service_of_that_day(self):
        job = self.new_job(days=2)
        attendance_id = self.check_in(job)
        body = {"attendance_id": attendance_id,
                "check_out_latitude": "18.52", "check_out_longitude": "73.85"}
        self.start(job)
        self.assertEqual(self.client.post(
            "/api/attendance/check-out/", body, format="json").status_code, 400)
        self.next_day(job)
        body["attendance_id"] = self.check_in(job)
        self.assertEqual(self.client.post(
            "/api/attendance/check-out/", body, format="json").status_code, 200)

    def test_work_status_cannot_complete_the_job_early(self):
        job = self.new_job(days=3)

        def set_status(value):
            return self.client.post("/api/assignments/update-work-status/", {
                "assignment_id": job.id, "work_status": value}, format="json").status_code

        self.assertEqual(set_status("IN_PROGRESS"), 200)
        self.assertEqual(set_status("COMPLETED"), 400)
        self.assertEqual(self.states(job)[2], 0)
        self.next_day(job)
        self.next_day(job)
        Attendance.objects.create(
            caretaker=self.caretaker, assignment=job,
            attendance_date=job.care_request.preferred_date,
            status="PRESENT")
        self.assertEqual(set_status("COMPLETED"), 200)
        self.assertEqual(self.states(job), ("COMPLETED", "COMPLETED", 1))

    def test_admin_cannot_put_two_records_on_one_day(self):
        job = self.new_job(days=2)
        today = timezone.localdate()
        first = ServiceTracking.objects.create(
            assignment=job, caretaker=self.caretaker, service_date=today - timedelta(days=1))
        ServiceTracking.objects.create(
            assignment=job, caretaker=self.caretaker, service_date=today)
        self.client.force_authenticate(User.objects.get(email="superadmin@example.com"))
        response = self.client.post("/api/service-tracking/update/", {
            "tracking_id": first.id, "service_date": str(today)}, format="json")
        self.assertEqual(response.status_code, 400)
