
from django.db import models
from django.conf import settings

from apps.patients.models import Patient
from apps.customers.models import CustomerAddress
from apps.services.models import CareService


class CareRequest(models.Model):

    STATUS_CHOICES = [
        ("PENDING", "Pending"),
        ("REVIEWING", "Reviewing"),
        ("APPROVED", "Approved"),
        ("ASSIGNED", "Assigned"),
        ("IN_PROGRESS", "In Progress"),
        ("COMPLETED", "Completed"),
        ("CANCELLED", "Cancelled"),
        ("REJECTED", "Rejected"),
    ]

    customer = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.PROTECT,
        related_name="care_requests"
    )

    patient = models.ForeignKey(
        Patient,
        on_delete=models.PROTECT,
        related_name="care_requests"
    )

    service = models.ForeignKey(
        CareService,
        on_delete=models.PROTECT,
        related_name="care_requests"
    )

    address = models.ForeignKey(
        CustomerAddress,
        on_delete=models.PROTECT,
        related_name="care_requests"
    )

    medical_condition = models.TextField(blank=True)
    injury_details = models.TextField(blank=True)
    additional_requirements = models.TextField(blank=True)

    preferred_date = models.DateField()
    preferred_time = models.TimeField(null=True, blank=True)

    # How many days the caretaker is needed (price = service price x days).
    duration_days = models.PositiveIntegerField(default=1)

    status = models.CharField(
        max_length=20,
        choices=STATUS_CHOICES,
        default="PENDING"
    )

    # The caretaker admin who accepted this customer request. Other
    # admins then see it as "Accepted" and cannot act on it.
    handled_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="handled_care_requests"
    )
    handled_at = models.DateTimeField(null=True, blank=True)

    admin_notes = models.TextField(blank=True)
    rejection_reason = models.TextField(blank=True)

    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = "care_requests"
        ordering = ["-created_at"]

    def __str__(self):
        return f"Request #{self.id} - {self.customer.email}"
