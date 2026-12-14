from django.db import models
from django.conf import settings


class AuditLog(models.Model):

    ACTION_CHOICES = [
        ("CREATE", "Create"),
        ("UPDATE", "Update"),
        ("DELETE", "Delete"),
        ("LOGIN", "Login"),
        ("LOGOUT", "Logout"),
        ("APPROVE", "Approve"),
        ("REJECT", "Reject"),
        ("ASSIGN", "Assign"),
        ("CANCEL", "Cancel"),
        ("OTHER", "Other"),
    ]

    MODULE_CHOICES = [
        ("ACCOUNTS", "Accounts"),
        ("CUSTOMERS", "Customers"),
        ("CARETAKERS", "Caretakers"),
        ("ADMINISTRATORS", "Administrators"),
        ("PATIENTS", "Patients"),
        ("LOCATIONS", "Locations"),
        ("SERVICES", "Services"),
        ("CARE_REQUESTS", "Care Requests"),
        ("ASSIGNMENTS", "Assignments"),
        ("AVAILABILITY", "Availability"),
        ("ATTENDANCE", "Attendance"),
        ("SERVICE_TRACKING", "Service Tracking"),
        ("SUBSCRIPTIONS", "Subscriptions"),
        ("PAYMENTS", "Payments"),
        ("INVOICES", "Invoices"),
        ("RATINGS", "Ratings"),
        ("PERFORMANCE", "Performance"),
        ("COMPLAINTS", "Complaints"),
        ("NOTIFICATIONS", "Notifications"),
        ("DOCUMENTS", "Documents"),
        ("REPORTS", "Reports"),
        ("OTHER", "Other"),
    ]

    user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="audit_logs"
    )

    action = models.CharField(
        max_length=20,
        choices=ACTION_CHOICES
    )

    module = models.CharField(
        max_length=30,
        choices=MODULE_CHOICES
    )

    object_id = models.CharField(
        max_length=100,
        blank=True,
        null=True
    )

    description = models.TextField()

    old_data = models.JSONField(
        default=dict,
        blank=True
    )

    new_data = models.JSONField(
        default=dict,
        blank=True
    )

    ip_address = models.GenericIPAddressField(
        null=True,
        blank=True
    )

    request_method = models.CharField(
        max_length=10,
        blank=True,
        null=True
    )

    endpoint = models.CharField(
        max_length=255,
        blank=True,
        null=True
    )

    user_agent = models.TextField(
        blank=True,
        null=True
    )

    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        db_table = "audit_logs"
        ordering = ["-created_at"]

    def __str__(self):
        return f"{self.user} - {self.action} - {self.module}"