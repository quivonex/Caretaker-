from django.contrib import admin
from .models import AdministratorProfile, AdminRegionAssignment


@admin.register(AdministratorProfile)
class AdministratorProfileAdmin(admin.ModelAdmin):

    list_display = (
        "id",
        "user",
        "employee_code",
        "designation",
        "is_active",
        "created_at",
    )

    search_fields = ("user__email", "employee_code")
    list_filter = ("is_active", "designation")


@admin.register(AdminRegionAssignment)
class AdminRegionAssignmentAdmin(admin.ModelAdmin):

    list_display = (
        "id",
        "administrator",
        "state",
        "district",
        "taluka",
        "village",
        "is_active",
    )

    list_filter = ("state", "district", "is_active")