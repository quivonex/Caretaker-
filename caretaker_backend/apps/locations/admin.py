from django.contrib import admin

from .models import District, LocationState, Taluka, Village


@admin.register(LocationState)
class LocationStateAdmin(admin.ModelAdmin):
    list_display = ["id", "name", "code", "external_id", "is_active"]
    search_fields = ["name", "code"]


@admin.register(District)
class DistrictAdmin(admin.ModelAdmin):
    list_display = ["id", "name", "state", "external_id", "is_active"]
    list_filter = ["state"]
    search_fields = ["name"]


@admin.register(Taluka)
class TalukaAdmin(admin.ModelAdmin):
    list_display = ["id", "name", "district", "external_id", "is_active"]
    search_fields = ["name", "district__name"]
    raw_id_fields = ["district"]


@admin.register(Village)
class VillageAdmin(admin.ModelAdmin):
    list_display = ["id", "name", "pincode", "office_name", "office_type",
                    "taluka", "district", "is_delivery"]
    list_filter = ["office_type", "is_delivery"]
    search_fields = ["name", "pincode", "office_name"]
    raw_id_fields = ["district", "taluka"]
