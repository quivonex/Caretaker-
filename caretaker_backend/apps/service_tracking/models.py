from django.db import models
from django.conf import settings
from django.utils import timezone


class ServiceTracking(models.Model):

    STATUS_CHOICES = [
        ("IN_PROGRESS", "In Progress"),
        ("COMPLETED", "Completed"),
        ("CANCELLED", "Cancelled"),
    ]

    assignment = models.OneToOneField(
        "assignments.Assignment",
        on_delete=models.CASCADE,
        related_name="service_tracking"
    )

    caretaker = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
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

    def __str__(self):
        return f"Service Tracking #{self.id} - {self.caretaker.email}"