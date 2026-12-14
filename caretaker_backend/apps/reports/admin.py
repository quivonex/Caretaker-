from django.contrib import admin
from .models import Report


@admin.register(Report)
class ReportAdmin(admin.ModelAdmin):

    list_display = (
        "id",
        "title",
        "report_type",
        "generated_by",
        "created_at",
        "is_active",
    )

    list_filter = (
        "report_type",
        "is_active",
        "created_at",
    )

    search_fields = (
        "title",
        "generated_by__email",
    )

    readonly_fields = (
        "report_data",
        "generated_by",
        "created_at",
        "updated_at",
    )