from django.contrib import admin
from .models import Assignment


@admin.register(Assignment)
class AssignmentAdmin(admin.ModelAdmin):

    list_display = (
        "id",
        "care_request",
        "caretaker",
        "status",
        "assigned_at",
        "is_active",
    )

    list_filter = ("status", "is_active")
    search_fields = (
        "caretaker__email",
        "care_request__id",
    )