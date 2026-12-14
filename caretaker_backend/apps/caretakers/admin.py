
from django.contrib import admin
from .models import CaretakerProfile


@admin.register(CaretakerProfile)
class CaretakerProfileAdmin(admin.ModelAdmin):
    list_display = (
        "id",
        "employee_code",
        "user",
        "verification_status",
        "is_active",
        "created_at",
    )
    list_filter = ("verification_status", "is_active")
    search_fields = (
        "employee_code",
        "user__email",
        "user__first_name",
        "user__last_name",
    )


from .models import CaretakerPayout  # noqa: E402


@admin.register(CaretakerPayout)
class CaretakerPayoutAdmin(admin.ModelAdmin):
    list_display = ("id", "caretaker", "amount", "status", "paid_at", "created_at")
    list_filter = ("status",)
    search_fields = ("caretaker__email", "payment_reference")
