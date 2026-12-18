from rest_framework import serializers

from .models import EquipmentRequest


class EquipmentRequestSerializer(serializers.ModelSerializer):
    customer_email = serializers.EmailField(source="customer.email", read_only=True)
    customer_name = serializers.SerializerMethodField()
    patient_name = serializers.CharField(
        source="patient.patient_name", read_only=True, allow_null=True
    )
    address_details = serializers.SerializerMethodField()
    handled_by_email = serializers.EmailField(
        source="handled_by.email", read_only=True, allow_null=True
    )

    class Meta:
        model = EquipmentRequest
        fields = [
            "id", "request_number",
            "customer", "customer_email", "customer_name",
            "patient", "patient_name",
            "address", "address_details",
            "equipment_name", "quantity", "request_type",
            "required_from", "duration_days", "notes",
            "status", "quoted_amount", "admin_notes",
            "handled_by", "handled_by_email",
            "created_at", "updated_at",
        ]
        extra_kwargs = {"address": {"required": False}}
        read_only_fields = [
            "id", "request_number", "customer", "status", "quoted_amount",
            "admin_notes", "handled_by", "created_at", "updated_at",
        ]

    def get_customer_name(self, obj):
        return obj.customer.get_full_name() or obj.customer.email

    def get_address_details(self, obj):
        a = obj.address
        return ", ".join(
            x for x in [a.address_line_1, a.address_line_2, a.city, a.pincode] if x
        )

    def validate(self, attrs):
        request = self.context.get("request")
        patient = attrs.get("patient", getattr(self.instance, "patient", None))
        address = attrs.get("address", getattr(self.instance, "address", None))
        if address is None and patient is not None and patient.address_id:
            address = patient.address
            attrs["address"] = address
        if address is None and request and request.user.role == "CUSTOMER":
            from apps.customers.models import CustomerAddress
            address = (CustomerAddress.objects.filter(customer=request.user)
                       .order_by("-is_default", "-created_at").first())
            attrs["address"] = address
        if address is None:
            raise serializers.ValidationError(
                {"address": "Add a patient with an address first."})
        if request and request.user.role == "CUSTOMER":
            if patient and patient.customer_id != request.user.id:
                raise serializers.ValidationError(
                    {"patient": "You can select only your own patient."}
                )
            if address and address.customer_id != request.user.id:
                raise serializers.ValidationError(
                    {"address": "You can select only your own address."}
                )
        if attrs.get("quantity") is not None and attrs["quantity"] < 1:
            raise serializers.ValidationError({"quantity": "Must be at least 1."})
        return attrs
