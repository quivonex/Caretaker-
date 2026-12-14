from rest_framework import serializers
from .models import Report


class ReportSerializer(serializers.ModelSerializer):

    generated_by_email = serializers.EmailField(
        source="generated_by.email",
        read_only=True
    )

    class Meta:
        model = Report
        fields = "__all__"

        read_only_fields = [
            "id",
            "report_data",
            "generated_by",
            "is_active",
            "created_at",
            "updated_at",
        ]