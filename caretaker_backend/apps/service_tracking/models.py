from django.db import models
from django.conf import settings
from django.utils import timezone


class ServiceTracking(models.Model):

    STATUS_CHOICES = [
        ("IN_PROGRESS", "In Progress"),
        ("COMPLETED", "Completed"),
        ("CANCELLED", "Cancelled"),
    ]

    # One row per day: a booking can run for several days.
    assignment = models.ForeignKey(
        "assignments.Assignment",
        on_delete=models.PROTECT,
        related_name="service_tracking"
    )

    caretaker = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.PROTECT,
        related_name="service_tracking_records",
        limit_choices_to={"role": "CARETAKER"}
    )

    service_date = models.DateField(default=timezone.localdate)

    status = models.CharField(
        max_length=20,
        choices=STATUS_CHOICES,
        default="IN_PROGRESS"
    )

    started_at = models.DateTimeField(null=True, blank=True)
    ended_at = models.DateTimeField(null=True, blank=True)

    duration_minutes = models.PositiveIntegerField(default=0)

    start_location = models.CharField(
        max_length=255, blank=True, null=True
    )

    end_location = models.CharField(
        max_length=255, blank=True, null=True
    )

    notes = models.TextField(blank=True, null=True)

    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = "service_tracking"
        ordering = ["-created_at"]
        constraints = [
            models.UniqueConstraint(
                fields=["assignment", "service_date"],
                name="one_tracking_per_job_day"),
        ]

    def __str__(self):
        return f"Service Tracking #{self.id} - {self.caretaker.email}"