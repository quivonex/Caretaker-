from django.contrib import admin
from .models import ServiceCategory, CareService


@admin.register(ServiceCategory)
class ServiceCategoryAdmin(admin.ModelAdmin):

    list_display = (
        "id",
        "name",
        "is_active",
        "created_by",
        "created_at",
    )

    list_filter = ("is_active",)

    search_fields = ("name", "description")

    readonly_fields = ("created_at", "updated_at")


@admin.register(CareService)
class CareServiceAdmin(admin.ModelAdmin):

    list_display = (
        "id",
        "name",
        "category",
        "price",
        "duration_minutes",
        "is_active",
        "created_by",
        "created_at",
    )

    list_filter = (
        "category",
        "is_active",
    )

    search_fields = (
        "name",
        "description",
        "category__name",
    )

    readonly_fields = ("created_at", "updated_at")