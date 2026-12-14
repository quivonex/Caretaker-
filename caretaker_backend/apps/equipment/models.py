from django.conf import settings
from django.db import models


class EquipmentRequest(models.Model):
    """A customer asks for a medical instrument (wheelchair, oxygen
    concentrator, hospital bed ...). Every request goes to the
    caretaker admin, who approves, delivers and later collects it."""

    STATUS_CHOICES = [
        ("PENDING", "Pending"),
        ("APPROVED", "Approved"),
        ("DELIVERED", "Delivered"),
        ("RETURNED", "Returned"),
        ("CANCELLED", "Cancelled"),
        ("REJECTED", "Rejected"),
    ]

    REQUEST_TYPE_CHOICES = [
        ("RENT", "Rent"),
        ("PURCHASE", "Purchase"),
    ]

    request_number = models.CharField(max_length=50, unique=True, blank=True)

    customer = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.PROTECT,
        related_name="equipment_requests",
        limit_choices_to={"role": "CUSTOMER"},
    )
    patient = models.ForeignKey(
        "patients.Patient",
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="equipment_requests",
    )
    address = models.ForeignKey(
        "customers.CustomerAddress",
        on_delete=models.PROTECT,
        related_name="equipment_requests",
    )

    equipment_name = models.CharField(max_length=150)
    quantity = models.PositiveIntegerField(default=1)
    request_type = models.CharField(
        max_length=20, choices=REQUEST_TYPE_CHOICES, default="RENT"
    )
    required_from = models.DateField()
    duration_days = models.PositiveIntegerField(default=1)
    notes = models.TextField(blank=True, null=True)

    status = models.CharField(
        max_length=20, choices=STATUS_CHOICES, default="PENDING"
    )
    # Set by the admin; the customer can pay this amount.
    quoted_amount = models.DecimalField(
        max_digits=10, decimal_places=2, null=True, blank=True
    )
    admin_notes = models.TextField(blank=True, null=True)
    handled_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="handled_equipment_requests",
    )

    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = "equipment_requests"
        ordering = ["-created_at"]

    def save(self, *args, **kwargs):
        if not self.request_number:
            from django.utils import timezone
            self.request_number = (
                f"EQR-{timezone.now().strftime('%Y%m%d%H%M%S%f')}"
            )
        super().save(*args, **kwargs)

    def __str__(self):
        return f"{self.request_number} - {self.equipment_name}"
