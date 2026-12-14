from rest_framework import serializers
from .models import Assignment


class AssignmentSerializer(serializers.ModelSerializer):

    caretaker_email = serializers.EmailField(
        source="caretaker.email",
        read_only=True
    )

    care_request_id = serializers.IntegerField(
        source="care_request.id",
        read_only=True
    )

    # Request details the caretaker needs before accepting / visiting.
    patient_name = serializers.CharField(
        source="care_request.patient.patient_name", read_only=True)
    service_name = serializers.CharField(
        source="care_request.service.name", read_only=True)
    medical_condition = serializers.CharField(
        source="care_request.medical_condition", read_only=True)
    preferred_date = serializers.DateField(
        source="care_request.preferred_date", read_only=True)
    preferred_time = serializers.TimeField(
        source="care_request.preferred_time", read_only=True)
    duration_days = serializers.IntegerField(
        source="care_request.duration_days", read_only=True)
    customer_name = serializers.SerializerMethodField()
    customer_phone = serializers.SerializerMethodField()
    visit_address = serializers.SerializerMethodField()
    caretaker_name = serializers.SerializerMethodField()
    status_label = serializers.CharField(
        source="get_status_display", read_only=True)
    can_respond = serializers.SerializerMethodField()
    work_status_label = serializers.CharField(
        source="get_work_status_display", read_only=True)

    def get_customer_name(self, obj):
        a = obj.care_request.address
        return a.full_name if a else obj.care_request.customer.get_full_name()

    def get_customer_phone(self, obj):
        a = obj.care_request.address
        return (a.phone if a else None) or obj.care_request.customer.phone

    def get_visit_address(self, obj):
        a = obj.care_request.address
        if not a:
            return None
        return ", ".join(x for x in [
            a.address_line_1, a.address_line_2, a.landmark,
            a.city, a.state, a.pincode] if x)

    def get_caretaker_name(self, obj):
        return obj.caretaker.get_full_name() or obj.caretaker.email

    def get_can_respond(self, obj):
        return obj.status == "ASSIGNED"

    class Meta:
        model = Assignment
        fields = [
            "id",
            "care_request",
            "care_request_id",
            "caretaker",
            "caretaker_email",
            "caretaker_name",
            "patient_name",
            "service_name",
            "medical_condition",
            "preferred_date",
            "preferred_time",
            "duration_days",
            "customer_name",
            "customer_phone",
            "visit_address",
            "status_label",
            "work_status",
            "work_status_label",
            "work_notes",
            "work_updated_at",
            "can_respond",
            "assigned_by",
            "status",
            "admin_notes",
            "caretaker_remarks",
            "assigned_at",
            "responded_at",
            "updated_at",
            "is_active",
        ]

        read_only_fields = [
            "id",
            "assigned_by",
            "status",
            "work_status",
            "work_updated_at",
            "assigned_at",
            "responded_at",
            "updated_at",
        ]