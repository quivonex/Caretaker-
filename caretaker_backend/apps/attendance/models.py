
from django.db import models
from django.conf import settings


class Attendance(models.Model):

    STATUS_CHOICES = [
        ("PRESENT", "Present"),
        ("ABSENT", "Absent"),
        ("HALF_DAY", "Half Day"),
        ("LEAVE", "Leave"),
    ]

    caretaker = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="attendance_records",
        limit_choices_to={"role": "CARETAKER"}
    )

    assignment = models.ForeignKey(
        "assignments.Assignment",
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="attendance_records"
    )

    attendance_date = models.DateField()

    check_in = models.DateTimeField(null=True, blank=True)
    check_out = models.DateTimeField(null=True, blank=True)

    status = models.CharField(
        max_length=20,
        choices=STATUS_CHOICES,
        default="PRESENT"
    )

    working_hours = models.DecimalField(
        max_digits=6,
        decimal_places=2,
        default=0
    )

    check_in_location = models.CharField(
        max_length=255,
        blank=True,
        null=True
    )

    check_out_location = models.CharField(
        max_length=255,
        blank=True,
        null=True
    )

    # GPS + live photo (mock locations are refused, see attendance/geo.py)
    check_in_latitude = models.DecimalField(
        max_digits=9, decimal_places=6, null=True, blank=True)
    check_in_longitude = models.DecimalField(
        max_digits=9, decimal_places=6, null=True, blank=True)
    check_in_accuracy = models.DecimalField(
        max_digits=8, decimal_places=2, null=True, blank=True)
    check_in_photo = models.ImageField(
        upload_to="attendance/check_in/%Y/%m/", null=True, blank=True)
    check_out_latitude = models.DecimalField(
        max_digits=9, decimal_places=6, null=True, blank=True)
    check_out_longitude = models.DecimalField(
        max_digits=9, decimal_places=6, null=True, blank=True)
    check_out_accuracy = models.DecimalField(
        max_digits=8, decimal_places=2, null=True, blank=True)
    check_out_photo = models.ImageField(
        upload_to="attendance/check_out/%Y/%m/", null=True, blank=True)

    remarks = models.TextField(blank=True, null=True)

    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = "attendance"
        ordering = ["-attendance_date"]
        unique_together = ("caretaker", "attendance_date", "assignment")

    def __str__(self):
        return f"{self.caretaker.email} - {self.attendance_date}"
