from django.db import models
from django.conf import settings


class Report(models.Model):

    REPORT_TYPES = [
        ("CUSTOMER", "Customer Report"),
        ("CARETAKER", "Caretaker Report"),
        ("CARE_REQUEST", "Care Request Report"),
        ("ASSIGNMENT", "Assignment Report"),
        ("ATTENDANCE", "Attendance Report"),
        ("PAYMENT", "Payment Report"),
        ("INVOICE", "Invoice Report"),
        ("SUBSCRIPTION", "Subscription Report"),
        ("COMPLAINT", "Complaint Report"),
        ("ALL", "Complete System Report"),
    ]

    title = models.CharField(max_length=200)

    report_type = models.CharField(
        max_length=30,
        choices=REPORT_TYPES
    )

    date_from = models.DateField(null=True, blank=True)
    date_to = models.DateField(null=True, blank=True)

    description = models.TextField(blank=True, null=True)

    report_data = models.JSONField(default=dict, blank=True)

    generated_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        related_name="generated_reports"
    )

    is_active = models.BooleanField(default=True)

    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = "reports"
        ordering = ["-created_at"]

    def __str__(self):
        return f"{self.title} - {self.report_type}"