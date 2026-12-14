from django.db import models
from django.conf import settings


class Complaint(models.Model):

    CATEGORY_CHOICES = [
        ("SERVICE_QUALITY", "Service Quality"),
        ("CARETAKER_BEHAVIOUR", "Caretaker Behaviour"),
        ("LATE_SERVICE", "Late Service"),
        ("PAYMENT", "Payment"),
        ("SAFETY", "Safety"),
        ("EQUIPMENT", "Instrument / Equipment"),
        ("CUSTOMER_BEHAVIOUR", "Customer Behaviour"),
        ("WORKPLACE_SAFETY", "Workplace Safety"),
        ("SALARY", "Salary / Payout"),
        ("OTHER", "Other"),
    ]

    PRIORITY_CHOICES = [
        ("LOW", "Low"),
        ("MEDIUM", "Medium"),
        ("HIGH", "High"),
        ("URGENT", "Urgent"),
    ]

    STATUS_CHOICES = [
        ("OPEN", "Open"),
        ("ASSIGNED", "Assigned"),
        ("IN_PROGRESS", "In Progress"),
        ("RESOLVED", "Resolved"),
        ("REJECTED", "Rejected"),
        ("CLOSED", "Closed"),
    ]

    complaint_number = models.CharField(
        max_length=50,
        unique=True,
        blank=True
    )

    # Empty when a caretaker raises a general complaint (not about a visit).
    customer = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.PROTECT,
        related_name="customer_complaints",
        limit_choices_to={"role": "CUSTOMER"},
        null=True,
        blank=True
    )

    # Who wrote it: a customer or a caretaker.
    raised_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="raised_complaints"
    )

    caretaker = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="caretaker_complaints",
        limit_choices_to={"role": "CARETAKER"}
    )

    assignment = models.ForeignKey(
        "assignments.Assignment",
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="complaints"
    )

    equipment_request = models.ForeignKey(
        "equipment.EquipmentRequest",
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="complaints"
    )

    category = models.CharField(
        max_length=30,
        choices=CATEGORY_CHOICES,
        default="OTHER"
    )

    subject = models.CharField(max_length=200)

    description = models.TextField()

    priority = models.CharField(
        max_length=20,
        choices=PRIORITY_CHOICES,
        default="MEDIUM"
    )

    status = models.CharField(
        max_length=20,
        choices=STATUS_CHOICES,
        default="OPEN"
    )

    assigned_to = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="assigned_complaints"
    )

    resolution_notes = models.TextField(blank=True, null=True)

    resolved_at = models.DateTimeField(null=True, blank=True)

    closed_at = models.DateTimeField(null=True, blank=True)

    is_active = models.BooleanField(default=True)

    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = "complaints"
        ordering = ["-created_at"]

    def save(self, *args, **kwargs):
        if not self.complaint_number:
            from django.utils import timezone
            self.complaint_number = (
                f"CMP-{timezone.now().strftime('%Y%m%d%H%M%S%f')}"
            )
        super().save(*args, **kwargs)

    def __str__(self):
        return self.complaint_number