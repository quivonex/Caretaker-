from django.contrib import admin
from .models import CustomerAddress


@admin.register(CustomerAddress)
class CustomerAddressAdmin(admin.ModelAdmin):

    list_display = (
        "id",
        "customer",
        "full_name",
        "phone",
        "city",
        "state",
        "pincode",
        "address_type",
        "is_default",
        "created_at",
    )

    list_filter = (
        "address_type",
        "is_default",
        "state",
        "city",
    )

    search_fields = (
        "customer__email",
        "full_name",
        "phone",
        "city",
        "pincode",
    )

    readonly_fields = (
        "created_at",
        "updated_at",
    )