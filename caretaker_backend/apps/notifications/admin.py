from django.contrib import admin
from .models import Notification


@admin.register(Notification)
class NotificationAdmin(admin.ModelAdmin):

    list_display = (
        "id",
        "recipient",
        "title",
        "notification_type",
        "is_read",
        "is_active",
        "created_at",
    )

    list_filter = (
        "notification_type",
        "is_read",
        "is_active",
        "created_at",
    )

    search_fields = (
        "recipient__email",
        "title",
        "message",
    )

    readonly_fields = (
        "created_at",
        "read_at",
    )