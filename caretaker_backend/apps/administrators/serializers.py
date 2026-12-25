
from rest_framework import serializers
from django.core.exceptions import ValidationError
from django.contrib.auth.password_validation import validate_password
from apps.accounts.phones import normalize_phone
from django.contrib.auth import get_user_model
from .models import AdministratorProfile, AdminRegionAssignment
from apps.locations.models import (
    LocationState,
    District,
    Taluka,
    Village,
)

User = get_user_model()


class CreateAdministratorSerializer(serializers.Serializer):

    email = serializers.EmailField()
    password = serializers.CharField(write_only=True)
    phone = serializers.CharField(
        max_length=15, required=False, allow_blank=True
    )
    first_name = serializers.CharField(max_length=150)
    last_name = serializers.CharField(
        max_length=150, required=False, allow_blank=True
    )
    employee_code = serializers.CharField(max_length=50)
    designation = serializers.CharField(
        max_length=100, required=False,
        default="Caretaker Admin"
    )
    joining_date = serializers.DateField(
        required=False, allow_null=True
    )

    def validate_email(self, value):
        if User.objects.filter(email__iexact=value).exists():
            raise serializers.ValidationError(
                "This email is already registered."
            )
        return value

    def validate_phone(self, value):
        try:
            value = normalize_phone(value)
        except ValueError as exc:
            raise serializers.ValidationError(str(exc)) from exc
        if value and User.objects.filter(phone=value).exists():
            raise serializers.ValidationError(
                "This phone number is already registered."
            )
        return value

    def validate_password(self, value):
        try:
            validate_password(value)
        except ValidationError as exc:
            raise serializers.ValidationError(exc.messages) from exc
        return value

    def validate_employee_code(self, value):
        if AdministratorProfile.objects.filter(
            employee_code=value
        ).exists():
            raise serializers.ValidationError(
                "Employee code already exists."
            )
        return value


class AdministratorListSerializer(serializers.ModelSerializer):

    email = serializers.EmailField(source="user.email", read_only=True)
    phone = serializers.CharField(source="user.phone", read_only=True)
    first_name = serializers.CharField(
        source="user.first_name", read_only=True
    )
    last_name = serializers.CharField(
        source="user.last_name", read_only=True
    )
    role = serializers.CharField(source="user.role", read_only=True)

    class Meta:
        model = AdministratorProfile
        fields = [
            "id",
            "user",
            "email",
            "phone",
            "first_name",
            "last_name",
            "role",
            "employee_code",
            "designation",
            "joining_date",
            "is_active",
            "created_at",
            "updated_at",
        ]


class UpdateAdministratorSerializer(serializers.Serializer):

    first_name = serializers.CharField(
        max_length=150, required=False
    )
    last_name = serializers.CharField(
        max_length=150, required=False, allow_blank=True
    )
    phone = serializers.CharField(
        max_length=15, required=False, allow_blank=True
    )
    employee_code = serializers.CharField(
        max_length=50, required=False
    )
    designation = serializers.CharField(
        max_length=100, required=False
    )
    joining_date = serializers.DateField(
        required=False, allow_null=True
    )

    def validate_phone(self, value):
        user = self.context["profile"].user
        try:
            value = normalize_phone(value)
        except ValueError as exc:
            raise serializers.ValidationError(str(exc)) from exc
        if value and User.objects.filter(
            phone=value
        ).exclude(pk=user.pk).exists():
            raise serializers.ValidationError(
                "This phone number is already registered."
            )
        return value

    def validate_employee_code(self, value):
        profile = self.context["profile"]
        if AdministratorProfile.objects.filter(
            employee_code=value
        ).exclude(pk=profile.pk).exists():
            raise serializers.ValidationError(
                "Employee code already exists."
            )
        return value


class AdminRegionAssignmentSerializer(serializers.ModelSerializer):
    state_name = serializers.CharField(source="state.name", read_only=True)
    district_name = serializers.CharField(
        source="district.name", read_only=True, default=None)
    taluka_name = serializers.CharField(
        source="taluka.name", read_only=True, default=None)
    village_name = serializers.CharField(
        source="village.__str__", read_only=True, default=None)

    class Meta:
        model = AdminRegionAssignment
        fields = [
            "id",
            "administrator",
            "state",
            "state_name",
            "district",
            "district_name",
            "taluka",
            "taluka_name",
            "village",
            "village_name",
            "assigned_by",
            "is_active",
            "created_at",
            "updated_at",
        ]
        read_only_fields = [
            "id",
            "administrator",
            "assigned_by",
            "created_at",
            "updated_at",
        ]

    def validate(self, attrs):

        instance = self.instance

        state = attrs.get(
            "state",
            instance.state if instance else None
        )
        district = attrs.get(
            "district",
            instance.district if instance else None
        )
        taluka = attrs.get(
            "taluka",
            instance.taluka if instance else None
        )
        village = attrs.get(
            "village",
            instance.village if instance else None
        )

        if not state:
            raise serializers.ValidationError({
                "state": "State is required."
            })

        if district and district.state_id != state.id:
            raise serializers.ValidationError({
                "district": "District does not belong to selected state."
            })

        if taluka:
            if not district:
                raise serializers.ValidationError({
                    "district": "District is required when selecting taluka."
                })
            if taluka.district_id != district.id:
                raise serializers.ValidationError({
                    "taluka": "Taluka does not belong to selected district."
                })

        if village:
            # Some villages have no taluka; they sit under the district.
            if not district:
                raise serializers.ValidationError({
                    "district": "District is required when selecting village."
                })
            if village.district_id != district.id:
                raise serializers.ValidationError({
                    "village": "Village does not belong to selected district."
                })
            if village.taluka_id and not taluka:
                raise serializers.ValidationError({
                    "taluka": "Taluka is required when selecting village."
                })
            if village.taluka_id != (taluka.id if taluka else None):
                raise serializers.ValidationError({
                    "village": "Village does not belong to selected taluka."
                })

        return attrs
