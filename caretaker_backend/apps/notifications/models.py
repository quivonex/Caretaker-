from django.db import models
from django.conf import settings


class Notification(models.Model):

    TYPE_CHOICES = [
        ("CARE_REQUEST", "Care Request"),
        ("ASSIGNMENT", "Assignment"),
        ("ATTENDANCE", "Attendance"),
        ("PAYMENT", "Payment"),
        ("SUBSCRIPTION", "Subscription"),
        ("COMPLAINT", "Complaint"),
        ("RATING", "Rating"),
        ("SYSTEM", "System"),
        ("GENERAL", "General"),
    ]

    recipient = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="notifications"
    )

    title = models.CharField(max_length=200)

    message = models.TextField()

    notification_type = models.CharField(
        max_length=30,
        choices=TYPE_CHOICES,
        default="GENERAL"
    )

    reference_id = models.PositiveIntegerField(
        null=True,
        blank=True
    )

    action_url = models.CharField(
        max_length=500,
        blank=True,
        null=True
    )

    is_read = models.BooleanField(default=False)

    read_at = models.DateTimeField(null=True, blank=True)

    sent_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="sent_notifications"
    )

    is_active = models.BooleanField(default=True)

    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        db_table = "notifications"
        ordering = ["-created_at"]

    def __str__(self):
        return f"{self.title} - {self.recipient.email}"

class DeviceToken(models.Model):
    """Firebase Cloud Messaging token of a phone or browser."""

    PLATFORM_CHOICES = [
        ("ANDROID", "Android"),
        ("IOS", "iOS"),
        ("WEB", "Web"),
    ]

    user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="device_tokens"
    )

    token = models.CharField(max_length=500, unique=True)

    platform = models.CharField(
        max_length=10,
        choices=PLATFORM_CHOICES,
        default="ANDROID"
    )

    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = "device_tokens"
        ordering = ["-updated_at"]

    def __str__(self):
        return f"{self.user.email} - {self.platform}"
