from django.contrib import admin

from .models import EquipmentRequest


@admin.register(EquipmentRequest)
class EquipmentRequestAdmin(admin.ModelAdmin):
    list_display = ("request_number", "customer", "equipment_name",
                    "quantity", "request_type", "status", "created_at")
    list_filter = ("status", "request_type")
    search_fields = ("request_number", "equipment_name", "customer__email")
