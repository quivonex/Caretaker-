
from rest_framework import serializers
from apps.common.media import sign_file_data
from .models import Attendance


class AttendanceSerializer(serializers.ModelSerializer):

    caretaker_email = serializers.EmailField(
        source="caretaker.email",
        read_only=True
    )

    assignment_id = serializers.IntegerField(
        source="assignment.id",
        read_only=True
    )

    check_in_map_url = serializers.SerializerMethodField()
    check_out_map_url = serializers.SerializerMethodField()
    patient_name = serializers.CharField(
        source="assignment.care_request.patient.patient_name",
        read_only=True, default=None)
    service_name = serializers.CharField(
        source="assignment.care_request.service.name",
        read_only=True, default=None)

    caretaker_name = serializers.SerializerMethodField()

    def to_representation(self, instance):
        data = super().to_representation(instance)
        return sign_file_data(
            data, instance, ["check_in_photo", "check_out_photo"])

    def get_caretaker_name(self, obj):
        return obj.caretaker.get_full_name() or obj.caretaker.email

    @staticmethod
    def _map(lat, lng):
        if lat is None or lng is None:
            return None
        return f"https://maps.google.com/?q={lat},{lng}"

    def get_check_in_map_url(self, obj):
        return self._map(obj.check_in_latitude, obj.check_in_longitude)

    def get_check_out_map_url(self, obj):
        return self._map(obj.check_out_latitude, obj.check_out_longitude)

    class Meta:
        model = Attendance

        fields = [
            "id",
            "caretaker",
            "caretaker_email",
            "assignment",
            "assignment_id",
            "attendance_date",
            "check_in",
            "check_out",
            "status",
            "working_hours",
            "check_in_location",
            "check_out_location",
            "check_in_latitude",
            "check_in_longitude",
            "check_in_accuracy",
            "check_in_photo",
            "check_out_latitude",
            "check_out_longitude",
            "check_out_accuracy",
            "check_out_photo",
            "caretaker_name",
            "check_in_map_url",
            "check_out_map_url",
            "patient_name",
            "service_name",
            "remarks",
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
        check_in = attrs.get("check_in")
        check_out = attrs.get("check_out")

        if check_in and check_out and check_out <= check_in:
            raise serializers.ValidationError({
                "check_out": "Check-out must be after check-in."
            })

        hours = attrs.get("working_hours")
        if hours is not None and (hours < 0 or hours > 24):
            raise serializers.ValidationError({
                "working_hours": "Working hours must be from 0 to 24."
            })

        return attrs
