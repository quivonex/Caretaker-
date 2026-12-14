from django.contrib import admin
from .models import Payment


@admin.register(Payment)
class PaymentAdmin(admin.ModelAdmin):

    list_display = (
        "id",
        "customer",
        "amount",
        "payment_method",
        "status",
        "transaction_id",
        "created_at",
        "is_active",
    )

    list_filter = (
        "status",
        "payment_method",
        "is_active",
        "created_at",
    )

    search_fields = (
        "customer__email",
        "transaction_id",
        "gateway_payment_id",
    )

    readonly_fields = (
        "transaction_id",
        "verified_at",
        "created_at",
        "updated_at",
    )