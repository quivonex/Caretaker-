from rest_framework import serializers
from .models import Invoice


class InvoiceSerializer(serializers.ModelSerializer):

    customer_email = serializers.CharField(
        source="customer.email",
        read_only=True
    )

    payment_id = serializers.IntegerField(
        source="payment.id",
        read_only=True
    )

    generated_by_email = serializers.CharField(
        source="generated_by.email",
        read_only=True
    )

    class Meta:
        model = Invoice
        fields = "__all__"

        read_only_fields = [
            "id",
            "invoice_number",
            "customer",
            "payment",
            "subtotal",
            "tax_amount",
            "total_amount",
            "generated_by",
            "invoice_date",
            "created_at",
            "updated_at",
        ]