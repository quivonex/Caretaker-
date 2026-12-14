from rest_framework import serializers
from .models import CaretakerPerformance


class CaretakerPerformanceSerializer(serializers.ModelSerializer):

    caretaker_email = serializers.CharField(
        source="caretaker.email",
        read_only=True
    )

    generated_by_email = serializers.CharField(
        source="generated_by.email",
        read_only=True
    )

    class Meta:
        model = CaretakerPerformance
        fields = "__all__"

        read_only_fields = [
            "id",
            "total_assignments",
            "completed_assignments",
            "cancelled_assignments",
            "total_attendance_days",
            "total_working_hours",
            "average_rating",
            "total_ratings",
            "performance_score",
            "performance_status",
            "generated_by",
            "created_at",
            "updated_at",
        ]