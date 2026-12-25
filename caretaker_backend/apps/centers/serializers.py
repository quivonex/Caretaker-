import json

from rest_framework import serializers
from apps.common.media import sign_file_data
from apps.common.params import copy_data

from .models import CareCenter


class CareCenterSerializer(serializers.ModelSerializer):
    admin_name = serializers.SerializerMethodField()
    admin_phone = serializers.CharField(source="owner.phone", read_only=True)
    district_name = serializers.CharField(source="district.name", read_only=True, default=None)

    def to_representation(self, instance):
        data = super().to_representation(instance)
        return sign_file_data(data, instance, ["photo", "upi_qr"])

    class Meta:
        model = CareCenter
        fields = [
            "id", "owner", "admin_name", "admin_phone", "has_center",
            "name", "description", "address", "city", "district", "district_name",
            "pincode", "phone", "photo", "capacity", "facilities",
            "daily_rate", "monthly_rate", "upi_id", "upi_qr",
            "is_active", "created_at", "updated_at",
        ]
        read_only_fields = ["id", "owner", "created_at", "updated_at"]

    def get_admin_name(self, obj):
        return obj.owner.get_full_name() or obj.owner.email

    def to_internal_value(self, data):
        # Multipart forms send the facilities list as a JSON string.
        if hasattr(data, "get") and isinstance(data.get("facilities"), str):
            data = copy_data(data)
            raw = data.get("facilities")
            try:
                parsed = json.loads(raw) if raw.strip() else []
            except ValueError:
                parsed = [x.strip() for x in raw.split(",") if x.strip()]
            if hasattr(data, "setlist"):
                data = {k: data.get(k) for k in data.keys()}
            data["facilities"] = parsed
        return super().to_internal_value(data)

    def validate_facilities(self, value):
        if not isinstance(value, list):
            raise serializers.ValidationError("Send a list of facilities.")
        clean = []
        for item in value:
            if isinstance(item, str):
                if item.strip():
                    clean.append(item.strip())
            elif isinstance(item, dict) and str(item.get("name") or "").strip():
                clean.append({
                    "name": str(item["name"]).strip(),
                    "rate": str(item.get("rate") or "") or None,
                    "unit": str(item.get("unit") or "") or None,
                })
            else:
                raise serializers.ValidationError(
                    "Each facility is a name or {name, rate, unit}.")
        return clean

    def validate_upi_id(self, value):
        import re
        value = (value or "").strip().lower()
        if value and not re.fullmatch(r"[a-z0-9.\-_]{2,256}@[a-z][a-z0-9]{1,64}", value):
            raise serializers.ValidationError("Enter a valid UPI ID (e.g. name@okaxis).")
        return value

    def validate_pincode(self, value):
        if value and not (value.isdigit() and len(value) == 6):
            raise serializers.ValidationError("Pincode must be 6 digits.")
        return value

    def validate(self, attrs):
        has_center = attrs.get("has_center", getattr(self.instance, "has_center", False))
        if has_center:
            name = attrs.get("name", getattr(self.instance, "name", ""))
            if not (name or "").strip():
                raise serializers.ValidationError({"name": "Center name is required."})
            daily = attrs.get("daily_rate", getattr(self.instance, "daily_rate", None))
            monthly = attrs.get("monthly_rate", getattr(self.instance, "monthly_rate", None))
            if not daily and not monthly:
                raise serializers.ValidationError(
                    {"daily_rate": "Enter the daily or monthly rate."})
        for f in ("daily_rate", "monthly_rate"):
            if attrs.get(f) is not None and attrs[f] < 0:
                raise serializers.ValidationError({f: "Rate cannot be negative."})
        return attrs
