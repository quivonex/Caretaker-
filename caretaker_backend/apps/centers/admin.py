from django.contrib import admin

from .models import CareCenter


@admin.register(CareCenter)
class CareCenterAdmin(admin.ModelAdmin):
    list_display = ("name", "owner", "has_center", "city", "daily_rate",
                    "monthly_rate", "is_active")
    list_filter = ("has_center", "is_active")
    search_fields = ("name", "owner__email", "city")
