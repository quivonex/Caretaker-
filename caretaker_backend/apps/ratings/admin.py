from django.contrib import admin
from .models import Rating


@admin.register(Rating)
class RatingAdmin(admin.ModelAdmin):

    list_display = (
        "id",
        "customer",
        "caretaker",
        "assignment",
        "rating",
        "is_approved",
        "is_active",
        "created_at",
    )

    list_filter = (
        "rating",
        "is_approved",
        "is_active",
        "created_at",
    )

    search_fields = (
        "customer__email",
        "caretaker__email",
        "review",
    )

    readonly_fields = (
        "created_at",
        "updated_at",
        "moderated_at",
    )