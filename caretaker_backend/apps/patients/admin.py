from django.contrib import admin
from .models import Patient


@admin.register(Patient)
class PatientAdmin(admin.ModelAdmin):

    list_display = (
        "id",
        "patient_name",
        "customer",
        "gender",
        "relationship",
        "phone",
        "blood_group",
        "is_primary",
        "is_active",
        "created_at",
    )

    list_filter = (
        "gender",
        "relationship",
        "blood_group",
        "is_primary",
        "is_active",
    )

    search_fields = (
        "patient_name",
        "customer__email",
        "phone",
    )

    readonly_fields = (
        "created_at",
        "updated_at",
    )