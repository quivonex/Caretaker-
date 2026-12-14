
from django.contrib import admin
from .models import CareRequest


@admin.register(CareRequest)
class CareRequestAdmin(admin.ModelAdmin):
    list_display = (
        "id",
        "customer",
        "patient",
        "service",
        "preferred_date",
        "status",
        "created_at",
    )
    list_filter = ("status", "preferred_date", "created_at")
    search_fields = (
        "customer__email",
        "patient__patient_name",
        "service__name",
    )
