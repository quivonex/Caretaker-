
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

    CARE_BASIS_CHOICES = [
        ("DAILY", "Daily"),
        ("WEEKLY", "Weekly"),
        ("MONTHLY", "Monthly"),
    ]
    care_basis = models.CharField(
        max_length=10, choices=CARE_BASIS_CHOICES, default="DAILY")
    # Daily duty hours of the caretaker.
    time_from = models.TimeField(null=True, blank=True)
    time_to = models.TimeField(null=True, blank=True)

    # Care at the patient's home, or the patient stays at a care center.
    CARE_LOCATION_CHOICES = [
        ("HOME", "At home"),
        ("CENTER", "At care center"),
    ]
    care_location = models.CharField(
        max_length=10, choices=CARE_LOCATION_CHOICES, default="HOME")
    care_center = models.ForeignKey(
        "centers.CareCenter",
        on_delete=models.PROTECT,
        null=True,
        blank=True,
        related_name="care_requests",
    )

    # Who gives the caretaker a place to stay and food.
    PROVIDER_CHOICES = [
        ("CUSTOMER", "Customer"),
        ("CARETAKER_ADMIN", "Caretaker admin / center"),
        ("CARETAKER", "Caretaker (self)"),
    ]
    accommodation_by = models.CharField(
        max_length=20, choices=PROVIDER_CHOICES, blank=True)
    meals_by = models.CharField(
        max_length=20, choices=PROVIDER_CHOICES, blank=True)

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
