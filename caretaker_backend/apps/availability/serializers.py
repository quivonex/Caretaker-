
from rest_framework import serializers
from .models import CaretakerAvailability


class CaretakerAvailabilitySerializer(serializers.ModelSerializer):

    caretaker_email = serializers.EmailField(
        source="caretaker.email",
        read_only=True
    )

    class Meta:
        model = CaretakerAvailability
        fields = [
            "id",
            "caretaker",
            "caretaker_email",
            "day",
            "start_time",
            "end_time",
            "is_available",
            "created_at",
            "updated_at",
        ]

        read_only_fields = [
            "id",
            "caretaker",
            "created_at",
            "updated_at",
        ]

    def validate(self, attrs):
        start_time = attrs.get(
            "start_time",
            getattr(self.instance, "start_time", None)
        )

        end_time = attrs.get(
            "end_time",
            getattr(self.instance, "end_time", None)
        )

        if start_time and end_time and start_time >= end_time:
            raise serializers.ValidationError({
                "end_time": "End time must be greater than start time."
            })

        return attrs
