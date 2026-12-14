from django.contrib import admin
from .models import CaretakerPerformance


@admin.register(CaretakerPerformance)
class CaretakerPerformanceAdmin(admin.ModelAdmin):

    list_display = (
        "id",
        "caretaker",
        "period_start",
        "period_end",
        "completed_assignments",
        "average_rating",
        "performance_score",
        "performance_status",
        "is_active",
    )

    list_filter = (
        "performance_status",
        "is_active",
        "period_start",
        "period_end",
    )

    search_fields = ("caretaker__email",)

    readonly_fields = (
        "created_at",
        "updated_at",
    )