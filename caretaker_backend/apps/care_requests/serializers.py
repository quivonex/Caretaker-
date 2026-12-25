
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
    patient_age = serializers.SerializerMethodField()
    patient_gender = serializers.CharField(source="patient.gender", read_only=True)
    doctor_name = serializers.CharField(source="patient.doctor_name", read_only=True)
    doctor_phone = serializers.CharField(source="patient.doctor_phone", read_only=True)
    doctor_hospital = serializers.CharField(source="patient.doctor_hospital", read_only=True)
    care_center_name = serializers.CharField(
        source="care_center.name", read_only=True, default=None)
    care_basis_label = serializers.CharField(source="get_care_basis_display", read_only=True)
    care_location_label = serializers.CharField(
        source="get_care_location_display", read_only=True)
    status_label = serializers.CharField(source="get_status_display", read_only=True)
    payment = serializers.SerializerMethodField()
    payment_status = serializers.SerializerMethodField()

    def get_patient_age(self, obj):
        return obj.patient.current_age if obj.patient_id else None

    def _payment(self, obj):
        cache = getattr(self, "_payment_cache", None)
        if cache is None:
            cache = self._payment_cache = {}
        if obj.id not in cache:
            from apps.payments.status import payment_info
            from apps.payments.targets import care_request_amount
            cache[obj.id] = payment_info(obj.payments.all(), care_request_amount(obj))
        return cache[obj.id]

    def get_payment(self, obj):
        return self._payment(obj)

    def get_payment_status(self, obj):
        return self._payment(obj)["payment_status"]

    def to_representation(self, instance):
        data = super().to_representation(instance)
        request = self.context.get("request")
        user = getattr(request, "user", None)
        if (
            getattr(user, "role", None) == "CARETAKER_ADMIN"
            and instance.handled_by_id
            and instance.handled_by_id != user.id
        ):
            for field in (
                "customer_email", "customer_name", "customer_phone",
                "address", "address_details", "medical_condition",
                "injury_details", "additional_requirements",
                "doctor_name", "doctor_phone", "doctor_hospital",
            ):
                data[field] = None
        return data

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
        from apps.assignments.serializers import caretaker_card
        rows = []
        assignments = getattr(obj, "_active_assignments", None)
        if assignments is None:
            assignments = obj.assignments.filter(is_active=True).select_related(
                "caretaker", "caretaker__caretaker_profile")
        for a in assignments:
            row = {
                "assignment_id": a.id,
                "caretaker_id": a.caretaker_id,
                "caretaker_name": a.caretaker.get_full_name() or a.caretaker.email,
                "status": a.status,
                "status_label": a.get_status_display(),
                "work_status": getattr(a, "work_status", None),
                "customer_decision": a.customer_decision,
                "customer_decision_label": a.get_customer_decision_display(),
                "customer_remarks": a.customer_remarks,
            }
            row.update(caretaker_card(a.caretaker, self.context.get("request")))
            rows.append(row)
        return rows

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
            "agreed_amount",
            "care_basis",
            "care_basis_label",
            "time_from",
            "time_to",
            "care_location",
            "care_location_label",
            "care_center",
            "care_center_name",
            "accommodation_by",
            "meals_by",
            "patient_age",
            "patient_gender",
            "doctor_name",
            "doctor_phone",
            "doctor_hospital",
            "estimated_amount",
            "payment_status",
            "payment",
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
            "status_label",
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
            "agreed_amount",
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

        if patient and not patient.is_active:
            raise serializers.ValidationError({
                "patient": "This patient is inactive."
            })

        if service and not service.is_active:
            raise serializers.ValidationError({
                "service": "Selected service is not active."
            })

        location = attrs.get("care_location", getattr(self.instance, "care_location", "HOME"))
        center = attrs.get("care_center", getattr(self.instance, "care_center", None))
        if location == "CENTER":
            if center is None:
                raise serializers.ValidationError({
                    "care_center": "Select the care center for the patient."})
            if not (center.has_center and center.is_active):
                raise serializers.ValidationError({
                    "care_center": "This care center is not taking patients."})
        elif "care_location" in attrs or "care_center" in attrs:
            attrs["care_center"] = None

        # No booking in the past: start date today or later, and a start
        # time still to come when the date is today.
        if self.instance is None or any(
                k in attrs for k in ("preferred_date", "preferred_time", "time_from")):
            from .scheduling import future_error, past_error
            date = attrs.get("preferred_date", getattr(self.instance, "preferred_date", None))
            start = attrs.get("time_from", getattr(self.instance, "time_from", None)) \
                or attrs.get("preferred_time", getattr(self.instance, "preferred_time", None))
            error = past_error(date, start)
            if error:
                key = "preferred_date" if "Date" in error else "time_from"
                raise serializers.ValidationError({key: error})
            error = future_error(date)
            if error:
                raise serializers.ValidationError({"preferred_date": error})

        days = attrs.get("duration_days")
        if days is not None and not 1 <= days <= 365:
            raise serializers.ValidationError({
                "duration_days": "Days must be between 1 and 365."
            })

        return attrs
