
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
    taluka_name = serializers.CharField(
        source="taluka.name", read_only=True, default=None
    )
    district_name = serializers.CharField(source="district.name", read_only=True)
    state_id = serializers.IntegerField(source="district.state_id", read_only=True)
    state_name = serializers.CharField(
        source="district.state.name", read_only=True
    )
    office_type_label = serializers.CharField(
        source="get_office_type_display", read_only=True
    )
    # "Pimpri (411018)": names repeat, so dropdowns show the pincode too
    label = serializers.CharField(source="__str__", read_only=True)

    class Meta:
        model = Village
        fields = "__all__"
        read_only_fields = ["id", "external_id", "created_at", "updated_at"]
        extra_kwargs = {"district": {"required": False}}

    def validate_pincode(self, value):
        if value and (len(value) != 6 or not value.isdigit()):
            raise serializers.ValidationError(
                "Pincode must contain exactly 6 digits."
            )
        return value

    def validate(self, attrs):
        taluka = attrs.get("taluka", getattr(self.instance, "taluka", None))
        district = attrs.get("district", getattr(self.instance, "district", None))

        # District can be left out when a taluka is given.
        if district is None and taluka is not None:
            district = taluka.district
            attrs["district"] = district
        if district is None:
            raise serializers.ValidationError(
                {"district": "District (or taluka) is required."}
            )
        if taluka is not None and taluka.district_id != district.id:
            raise serializers.ValidationError(
                {"taluka": "Taluka does not belong to selected district."}
            )

        # Names repeat (one row per post office), but not with the
        # same pincode in the same taluka / district.
        name = attrs.get("name", getattr(self.instance, "name", ""))
        pincode = attrs.get("pincode", getattr(self.instance, "pincode", ""))
        same = Village.objects.filter(
            district=district, taluka=taluka, name__iexact=name, pincode=pincode
        )
        if self.instance is not None:
            same = same.exclude(pk=self.instance.pk)
        if same.exists():
            raise serializers.ValidationError(
                {"name": "This village with this pincode already exists here."}
            )
        return attrs
