
from rest_framework import serializers
from .models import LocationState, District, Taluka, Village


class StateSerializer(serializers.ModelSerializer):
    class Meta:
        model = LocationState
        fields = "__all__"
        read_only_fields = ["id", "created_by", "created_at", "updated_at"]


class DistrictSerializer(serializers.ModelSerializer):
    state_name = serializers.CharField(source="state.name", read_only=True)

    class Meta:
        model = District
        fields = "__all__"
        read_only_fields = ["id", "created_at", "updated_at"]


class TalukaSerializer(serializers.ModelSerializer):
    district_name = serializers.CharField(source="district.name", read_only=True)
    state_name = serializers.CharField(
        source="district.state.name", read_only=True
    )

    class Meta:
        model = Taluka
        fields = "__all__"
        read_only_fields = ["id", "created_at", "updated_at"]


class VillageSerializer(serializers.ModelSerializer):
    taluka_name = serializers.CharField(source="taluka.name", read_only=True)
    district_name = serializers.CharField(
        source="taluka.district.name", read_only=True
    )
    state_name = serializers.CharField(
        source="taluka.district.state.name", read_only=True
    )

    class Meta:
        model = Village
        fields = "__all__"
        read_only_fields = ["id", "created_at", "updated_at"]

    def validate_pincode(self, value):
        if value and (len(value) != 6 or not value.isdigit()):
            raise serializers.ValidationError(
                "Pincode must contain exactly 6 digits."
            )
        return value
