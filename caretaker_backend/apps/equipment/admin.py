from django.contrib import admin

from .models import EquipmentItem, EquipmentRequest


@admin.register(EquipmentRequest)
class EquipmentRequestAdmin(admin.ModelAdmin):
    list_display = ("request_number", "customer", "equipment_name",
                    "quantity", "request_type", "status", "created_at")
    list_filter = ("status", "request_type")
    search_fields = ("request_number", "equipment_name", "customer__email")


@admin.register(EquipmentItem)
class EquipmentItemAdmin(admin.ModelAdmin):
    list_display = ("name", "owner", "mode", "sell_price", "rent_basis",
                    "rent_price", "stock", "is_active")
    list_filter = ("mode", "rent_basis", "is_active")
    search_fields = ("name", "owner__email")
