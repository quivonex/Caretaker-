from django.contrib import admin
from .models import Complaint


@admin.register(Complaint)
class ComplaintAdmin(admin.ModelAdmin):

    list_display = (
        "id",
        "complaint_number",
        "customer",
        "caretaker",
        "category",
        "priority",
        "status",
        "assigned_to",
        "created_at",
    )

    list_filter = (
        "category",
        "priority",
        "status",
        "is_active",
        "created_at",
    )

    search_fields = (
        "complaint_number",
        "customer__email",
        "caretaker__email",
        "subject",
    )

    readonly_fields = (
        "complaint_number",
        "created_at",
        "updated_at",
        "resolved_at",
        "closed_at",
    )