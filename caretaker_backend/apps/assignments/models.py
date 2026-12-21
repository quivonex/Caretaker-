from django.db import models
from django.conf import settings
from apps.care_requests.models import CareRequest


class Assignment(models.Model):

    STATUS_CHOICES = [
        ("ASSIGNED", "Assigned"),
        ("ACCEPTED", "Accepted"),
        ("REJECTED", "Rejected"),
        ("COMPLETED", "Completed"),
        ("CANCELLED", "Cancelled"),
        # Admin sent the request to several caretakers and another one
        # accepted it first.
        ("TAKEN", "Accepted by another caretaker"),
        # The customer did not want this caretaker.
        ("CUSTOMER_REJECTED", "Rejected by customer"),
    ]

    care_request = models.ForeignKey(
        CareRequest,
        on_delete=models.CASCADE,
        related_name="assignments"
    )

    caretaker = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="caretaker_assignments",
        limit_choices_to={"role": "CARETAKER"}
    )

    assigned_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="created_assignments"
    )

    status = models.CharField(
        max_length=20,
        choices=STATUS_CHOICES,
        default="ASSIGNED"
    )

    # Caretaker's progress on the job (updated from the caretaker app).
    WORK_STATUS_CHOICES = [
        ("NOT_STARTED", "Not started"),
        ("ON_THE_WAY", "On the way"),
        ("REACHED", "Reached patient"),
        ("IN_PROGRESS", "Work in progress"),
        ("COMPLETED", "Work completed"),
    ]
    work_status = models.CharField(
        max_length=20, choices=WORK_STATUS_CHOICES, default="NOT_STARTED")
    work_notes = models.TextField(blank=True, null=True)
    work_updated_at = models.DateTimeField(null=True, blank=True)

    # The customer's answer about the caretaker who was sent.
    CUSTOMER_DECISION_CHOICES = [
        ("PENDING", "Waiting for customer"),
        ("ACCEPTED", "Accepted by customer"),
        ("REJECTED", "Rejected by customer"),
    ]
    customer_decision = models.CharField(
        max_length=10, choices=CUSTOMER_DECISION_CHOICES, default="PENDING")
    customer_decision_at = models.DateTimeField(null=True, blank=True)
    customer_remarks = models.TextField(blank=True, default="")

    admin_notes = models.TextField(blank=True, null=True)
    caretaker_remarks = models.TextField(blank=True, null=True)

    assigned_at = models.DateTimeField(auto_now_add=True)
    responded_at = models.DateTimeField(null=True, blank=True)
    updated_at = models.DateTimeField(auto_now=True)

    is_active = models.BooleanField(default=True)

    class Meta:
        db_table = "assignments"
        ordering = ["-assigned_at"]

    def __str__(self):
        return f"Assignment #{self.id} - {self.caretaker.email}"