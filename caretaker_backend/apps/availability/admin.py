
from django.contrib import admin
from .models import CaretakerAvailability


@admin.register(CaretakerAvailability)
class CaretakerAvailabilityAdmin(admin.ModelAdmin):
    list_display = (
        "id",
        "caretaker",
        "day",
        "start_time",
        "end_time",
        "is_available",
    )
    list_filter = ("day", "is_available")
    search_fields = ("caretaker__email",)
