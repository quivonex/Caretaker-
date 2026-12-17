
from rest_framework import serializers
from .models import CareRequest


class CareRequestSerializer(serializers.ModelSerializer):
    customer_email = serializers.EmailField(
        source="customer.email", read_only=True
    )
    patient_name = serializers.CharField(
        source="patient.patient_name", read_only=True
    )
    service_name = serializers.CharField(
        source="service.name", read_only=True
    )
    address_details = serializers.CharField(
        source="address.address_line_1", read_only=True
    )

    estimated_amount = serializers.SerializerMethodField()
    handled_by_email = serializers.EmailField(
        source="handled_by.email", read_only=True, default=None)
    handled_by_name = serializers.SerializerMethodField()
    accepted_by_me = serializers.SerializerMethodField()
    accepted_by_other = serializers.SerializerMethodField()
    customer_name = serializers.SerializerMethodField()
    customer_phone = serializers.SerializerMethodField()
    caretakers = serializers.SerializerMethodField()

    def _me(self):
        request = self.context.get("request")
        return getattr(request, "user", None)

    def get_handled_by_name(self, obj):
        h = obj.handled_by
        return (h.get_full_name() or h.email) if h else None

    def get_accepted_by_me(self, obj):
        me = self._me()
        return bool(me and obj.handled_by_id and obj.handled_by_id == me.id)

    def get_accepted_by_other(self, obj):
        me = self._me()
        return bool(obj.handled_by_id and (not me or obj.handled_by_id != me.id))

    def get_customer_name(self, obj):
        return obj.customer.get_full_name() or obj.customer.email

    def get_customer_phone(self, obj):
        return (obj.address.phone if obj.address_id else None) or obj.customer.phone

    def get_caretakers(self, obj):
        """Caretakers this request was sent to, with their answer and
        work status."""
        return [
            {
                "assignment_id": a.id,
                "caretaker_id": a.caretaker_id,
                "caretaker_name": a.caretaker.get_full_name() or a.caretaker.email,
                "status": a.status,
                "work_status": getattr(a, "work_status", None),
            }
            for a in obj.assignments.filter(is_active=True).select_related("caretaker")
        ]

    def get_estimated_amount(self, obj):
        from apps.payments.targets import care_request_amount
        return str(care_request_amount(obj))

    class Meta:
        model = CareRequest
        fields = [
            "id",
            "customer",
            "customer_email",
            "patient",
            "patient_name",
            "service",
            "service_name",
            "address",
            "address_details",
            "medical_condition",
            "injury_details",
            "additional_requirements",
            "preferred_date",
            "preferred_time",
            "duration_days",
            "estimated_amount",
            "handled_by",
            "handled_by_email",
            "handled_by_name",
            "handled_at",
            "accepted_by_me",
            "accepted_by_other",
            "customer_name",
            "customer_phone",
            "caretakers",
            "status",
            "admin_notes",
            "rejection_reason",
            "created_at",
            "updated_at",
        ]
        extra_kwargs = {"address": {"required": False}}
        read_only_fields = [
            "id",
            "customer",
            "status",
            "admin_notes",
            "rejection_reason",
            "handled_by",
            "handled_at",
            "created_at",
            "updated_at",
        ]

    def validate(self, attrs):
        request = self.context.get("request")
        patient = attrs.get("patient", getattr(self.instance, "patient", None))
        address = attrs.get("address", getattr(self.instance, "address", None))
        # The patient's own address is used when none is picked.
        if address is None and patient is not None and patient.address_id:
            address = patient.address
            attrs["address"] = address
        if address is None:
            raise serializers.ValidationError({
                "address": "Add the patient's address first (Patients > Edit)."
            })
        service = attrs.get("service", getattr(self.instance, "service", None))

        if request and request.user.role == "CUSTOMER":
            if patient and patient.customer_id != request.user.id:
                raise serializers.ValidationError({
                    "patient": "You can select only your own patient."
                })

            if address and address.customer_id != request.user.id:
                raise serializers.ValidationError({
                    "address": "You can select only your own address."
                })

        if service and not service.is_active:
            raise serializers.ValidationError({
                "service": "Selected service is not active."
            })

        days = attrs.get("duration_days")
        if days is not None and not 1 <= days <= 365:
            raise serializers.ValidationError({
                "duration_days": "Days must be between 1 and 365."
            })

        return attrs
