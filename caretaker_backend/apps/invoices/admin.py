from django.contrib import admin
from .models import Invoice


@admin.register(Invoice)
class InvoiceAdmin(admin.ModelAdmin):
    list_display = (
        "id",
        "invoice_number",
        "customer",
        "payment",
        "total_amount",
        "status",
        "invoice_date",
    )

    list_filter = ("status", "invoice_date")
    search_fields = ("invoice_number", "customer__email")
    readonly_fields = (
        "invoice_number",
        "invoice_date",
        "created_at",
        "updated_at",
    )