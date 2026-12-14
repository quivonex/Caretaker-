from django.contrib import admin
from .models import ServiceTracking


@admin.register(ServiceTracking)
class ServiceTrackingAdmin(admin.ModelAdmin):

    list_display = (
        "id",
        "assignment",
        "caretaker",
        "service_date",
        "status",
        "started_at",
        "ended_at",
        "duration_minutes",
    )

    list_filter = ("status", "service_date")

    search_fields = (
        "caretaker__email",
        "assignment__id",
    )