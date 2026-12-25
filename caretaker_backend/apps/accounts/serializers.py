
from django.contrib.auth import get_user_model
from django.contrib.auth.password_validation import validate_password

from rest_framework import serializers
from .phones import normalize_phone


User = get_user_model()


class CustomerRegistrationSerializer(serializers.ModelSerializer):

    password = serializers.CharField(
        write_only=True,
        required=True,
        validators=[validate_password]
    )

    confirm_password = serializers.CharField(
        write_only=True,
        required=True
    )

    first_name = serializers.CharField(required=True, max_length=150)

    class Meta:
        model = User

        fields = [
            "id",
            "first_name",
            "last_name",
            "email",
            "phone",
            "password",
            "confirm_password",
            "role",
            "is_verified",
            "created_at",
        ]

        read_only_fields = [
            "id",
            "role",
            "is_verified",
            "created_at",
        ]

    def validate(self, attrs):

        if attrs["password"] != attrs["confirm_password"]:
            raise serializers.ValidationError({
                "confirm_password": "Passwords do not match."
            })

        return attrs

    def validate_phone(self, value):
        try:
            phone = normalize_phone(value)
        except ValueError as exc:
            raise serializers.ValidationError(str(exc)) from exc
        if phone and User.objects.filter(phone=phone).exists():
            raise serializers.ValidationError("This phone number is already registered.")
        return phone

    def create(self, validated_data):

        validated_data.pop("confirm_password")

        password = validated_data.pop("password")

        user = User.objects.create_user(
            email=validated_data["email"],
            password=password,
            first_name=validated_data.get("first_name", ""),
            last_name=validated_data.get("last_name", ""),
            phone=validated_data.get("phone"),
            role=User.Roles.CUSTOMER,
        )

        return user




# ==========================================================
# SERIALIZER NAME: Update Profile
# USED BY:
#   1. CUSTOMER MOBILE APP
#   2. CARETAKER MOBILE APP
#   3. CARETAKER ADMIN PANEL
#   4. SUPER ADMIN PANEL
# PURPOSE: Update logged-in user's personal information
# ==========================================================

class UpdateProfileSerializer(serializers.ModelSerializer):

    class Meta:
        model = User

        fields = [
            "first_name",
            "last_name",
            "phone",
        ]

    def validate_phone(self, value):
        try:
            phone = normalize_phone(value)
        except ValueError as exc:
            raise serializers.ValidationError(str(exc)) from exc
        if phone and User.objects.filter(phone=phone).exclude(
                id=self.instance.id).exists():
            raise serializers.ValidationError(
                "This phone number is already registered.")
        return phone
    
    
    
    # ==========================================================
# API NAME: Change Password API
# ACCESS: All Authenticated Users
# USED BY:
# 1. Customer Mobile App
# 2. Caretaker Mobile App
# 3. Caretaker Admin Panel
# 4. Super Admin Panel
# PURPOSE: Change logged-in user's password
# METHOD: POST
# AUTHENTICATION: Bearer Token Required
# ==========================================================

from django.contrib.auth.password_validation import validate_password
from rest_framework import serializers


class ChangePasswordSerializer(serializers.Serializer):
    old_password = serializers.CharField(write_only=True)
    new_password = serializers.CharField(write_only=True)
    confirm_password = serializers.CharField(write_only=True)

    def validate(self, attrs):
        user = self.context["request"].user

        if not user.check_password(attrs["old_password"]):
            raise serializers.ValidationError({
                "old_password": "Old password is incorrect."
            })

        if attrs["new_password"] != attrs["confirm_password"]:
            raise serializers.ValidationError({
                "confirm_password": "New password and confirm password do not match."
            })

        validate_password(attrs["new_password"], user)

        if attrs["old_password"] == attrs["new_password"]:
            raise serializers.ValidationError({
                "new_password": "New password must be different from old password."
            })

        return attrs