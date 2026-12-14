from rest_framework import serializers
from .models import Complaint


class ComplaintSerializer(serializers.ModelSerializer):

    customer_email = serializers.CharField(
        source="customer.email",
        read_only=True,
        allow_null=True,
        default=None
    )

    raised_by_email = serializers.CharField(
        source="raised_by.email",
        read_only=True,
        default=None
    )

    raised_by_role = serializers.CharField(
        source="raised_by.role",
        read_only=True,
        default=None
    )

    caretaker_email = serializers.CharField(
        source="caretaker.email",
        read_only=True,
        allow_null=True
    )

    assigned_to_email = serializers.CharField(
        source="assigned_to.email",
        read_only=True,
        allow_null=True
    )

    equipment_name = serializers.CharField(
        source="equipment_request.equipment_name",
        read_only=True,
        allow_null=True
    )

    class Meta:
        model = Complaint
        fields = "__all__"

        read_only_fields = [
            "id",
            "complaint_number",
            "customer",
            "caretaker",
            "assignment",
            "equipment_request",
            "status",
            "assigned_to",
            "resolution_notes",
            "resolved_at",
            "closed_at",
            "is_active",
            "created_at",
            "updated_at",
        ]