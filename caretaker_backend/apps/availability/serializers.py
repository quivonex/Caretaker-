
from rest_framework import serializers
from .models import CaretakerAvailability


WEEKDAYS = ["MONDAY", "TUESDAY", "WEDNESDAY", "THURSDAY",
            "FRIDAY", "SATURDAY", "SUNDAY"]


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
            "slot_date",
            "day",
            "start_time",
            "end_time",
            "is_available",
            "created_at",
            "updated_at",
        ]

        extra_kwargs = {"day": {"required": False}}
        # The caretaker is set by the view; the app checks duplicates.
        validators = []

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

        slot_date = attrs.get(
            "slot_date",
            getattr(self.instance, "slot_date", None)
        )

        if slot_date:
            # The weekday always follows the date.
            attrs["day"] = WEEKDAYS[slot_date.weekday()]
            # No slot in the past (date before today, or a time gone today).
            if self.instance is None or any(
                    k in attrs for k in ("slot_date", "start_time")):
                from apps.care_requests.scheduling import past_error
                error = past_error(slot_date, start_time)
                if error:
                    key = "slot_date" if "Date" in error else "start_time"
                    raise serializers.ValidationError({key: error})
        elif not attrs.get("day", getattr(self.instance, "day", None)):
            raise serializers.ValidationError({
                "slot_date": "Choose the date of the slot."
            })

        day = attrs.get("day", getattr(self.instance, "day", None))
        request = self.context.get("request")
        caretaker = (
            getattr(self.instance, "caretaker", None)
            or getattr(request, "user", None)
        )
        if caretaker and day and start_time and end_time:
            overlap = CaretakerAvailability.objects.filter(
                caretaker=caretaker, day=day,
                start_time__lt=end_time, end_time__gt=start_time)
            if self.instance:
                overlap = overlap.exclude(pk=self.instance.pk)
            if overlap.exists():
                raise serializers.ValidationError({
                    "start_time": "This slot overlaps another slot."
                })

        return attrs
