from rest_framework import serializers
from .models import Patient
from datetime import date


class PatientSerializer(serializers.ModelSerializer):

    class Meta:
        model = Patient

        fields = [
            "id",
            "patient_name",
            "date_of_birth",
            "gender",
            "relationship",
            "phone",
            "blood_group",
            "medical_condition",
            "allergies",
            "special_instructions",
            "is_primary",
            "is_active",
            "created_at",
            "updated_at",
        ]

        read_only_fields = [
            "id",
            "is_active",
            "created_at",
            "updated_at",
        ]

    def validate_date_of_birth(self, value):

        if value > date.today():
            raise serializers.ValidationError(
                "Date of birth cannot be in the future."
            )

        return value

    def validate_phone(self, value):

        if value:
            value = value.strip()

            if not value.isdigit():
                raise serializers.ValidationError(
                    "Phone number must contain only digits."
                )

            if len(value) < 10 or len(value) > 15:
                raise serializers.ValidationError(
                    "Phone number must be between 10 and 15 digits."
                )

        return value