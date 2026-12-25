from rest_framework import serializers
from apps.common.media import sign_file_data
from .models import Payment


class PaymentSerializer(serializers.ModelSerializer):

    customer_email = serializers.EmailField(
        source="customer.email",
        read_only=True
    )

    care_request_id = serializers.IntegerField(
        source="care_request.id",
        read_only=True,
        allow_null=True
    )

    subscription_id = serializers.IntegerField(
        source="subscription.id",
        read_only=True,
        allow_null=True
    )

    equipment_request_id = serializers.IntegerField(
        source="equipment_request.id",
        read_only=True,
        allow_null=True
    )

    purpose = serializers.SerializerMethodField()
    customer_name = serializers.SerializerMethodField()
    caretaker_names = serializers.SerializerMethodField()
    invoice_id = serializers.SerializerMethodField()

    verified_by_email = serializers.EmailField(
        source="verified_by.email",
        read_only=True,
        allow_null=True
    )
    status_label = serializers.CharField(source="get_status_display", read_only=True)
    paid_to_name = serializers.SerializerMethodField()
    commission = serializers.SerializerMethodField()

    def to_representation(self, instance):
        data = super().to_representation(instance)
        return sign_file_data(data, instance, ["payment_screenshot"])

    def get_paid_to_name(self, obj):
        u = obj.paid_to
        return (u.get_full_name() or u.email) if u else None

    def get_commission(self, obj):
        c = getattr(obj, "commission", None) if hasattr(obj, "commission") else None
        if not c:
            return None
        return {"id": c.id, "percent": str(c.percent), "amount": str(c.amount),
                "status": c.status, "status_label": c.get_status_display()}

    class Meta:
        model = Payment

        fields = [
            "id",
            "customer",
            "customer_email",
            "care_request",
            "care_request_id",
            "subscription",
            "subscription_id",
            "equipment_request",
            "equipment_request_id",
            "purpose",
            "customer_name",
            "caretaker_names",
            "invoice_id",
            "amount",
            "payment_method",
            "status",
            "status_label",
            "paid_to",
            "paid_to_name",
            "utr_number",
            "payment_screenshot",
            "commission",
            "transaction_id",
            "gateway_order_id",
            "gateway_payment_id",
            "verification_reference",
            "verified_by",
            "verified_by_email",
            "verified_at",
            "refund_reference",
            "refund_reason",
            "notes",
            "is_active",
            "created_at",
            "updated_at",
        ]

        read_only_fields = [
            "id",
            "customer",
            "care_request",
            "subscription",
            "equipment_request",
            "amount",
            "status",
            "paid_to",
            "utr_number",
            "payment_screenshot",
            "transaction_id",
            "gateway_order_id",
            "verification_reference",
            "verified_by",
            "verified_at",
            "refund_reference",
            "is_active",
            "created_at",
            "updated_at",
        ]

    def get_purpose(self, obj):
        if obj.care_request_id:
            cr = obj.care_request
            return f"{cr.service.name} - {cr.patient.patient_name}"
        if obj.subscription_id:
            return f"Plan: {obj.subscription.plan.name}"
        if obj.equipment_request_id:
            return f"Instrument: {obj.equipment_request.equipment_name}"
        return "Payment"

    def get_invoice_id(self, obj):
        invoice = getattr(obj, "invoice", None) if hasattr(obj, "invoice") else None
        return invoice.id if invoice else None

    def get_customer_name(self, obj):
        return obj.customer.get_full_name() or obj.customer.email

    def get_caretaker_names(self, obj):
        """Which caretaker the customer paid for (care request payments)."""
        if not obj.care_request_id:
            return []
        return [
            a.caretaker.get_full_name() or a.caretaker.email
            for a in obj.care_request.assignments.filter(
                is_active=True, status__in=["ACCEPTED", "COMPLETED"]
            ).select_related("caretaker")
        ]
