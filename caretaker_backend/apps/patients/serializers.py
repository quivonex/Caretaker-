from rest_framework import serializers
from .models import Patient
from apps.customers.models import CustomerAddress
from datetime import date


ADDRESS_FIELDS = ["address_line_1", "address_line_2", "landmark", "city",
                  "state", "pincode"]


class PatientSerializer(serializers.ModelSerializer):
    # Address is filled in the same form as the patient.
    address_line_1 = serializers.CharField(write_only=True, required=False,
                                           allow_blank=True, max_length=255)
    address_line_2 = serializers.CharField(write_only=True, required=False,
                                           allow_blank=True, max_length=255)
    landmark = serializers.CharField(write_only=True, required=False,
                                     allow_blank=True, max_length=150)
    city = serializers.CharField(write_only=True, required=False,
                                 allow_blank=True, max_length=100)
    state = serializers.CharField(write_only=True, required=False,
                                  allow_blank=True, max_length=100)
    pincode = serializers.CharField(write_only=True, required=False,
                                    allow_blank=True, max_length=10)
    address_details = serializers.SerializerMethodField()
    address_data = serializers.SerializerMethodField()
    gender_label = serializers.CharField(source="get_gender_display", read_only=True)

    def to_representation(self, instance):
        data = super().to_representation(instance)
        # Always send the current age (from date of birth when known).
        data["age"] = instance.current_age
        return data

    def get_address_details(self, obj):
        a = obj.address
        if not a:
            return None
        return ", ".join(x for x in [a.address_line_1, a.address_line_2,
                                      a.landmark, a.city, a.pincode] if x)

    def get_address_data(self, obj):
        a = obj.address
        if not a:
            return None
        return {f: getattr(a, f) for f in ADDRESS_FIELDS}

    def _pop_address(self, validated_data):
        return {f: validated_data.pop(f) for f in ADDRESS_FIELDS
                if f in validated_data}

    def _save_address(self, patient, data):
        if not data or not (data.get("address_line_1") or patient.address_id):
            return
        address = patient.address
        if address is None:
            address = CustomerAddress(customer=patient.customer,
                                      address_type="HOME")
        for f, v in data.items():
            setattr(address, f, v)
        address.full_name = patient.patient_name
        address.phone = (patient.phone or address.phone
                         or getattr(patient.customer, "phone", "") or "")
        for f in ["city", "state", "pincode"]:
            if getattr(address, f) is None:
                setattr(address, f, "")
        address.save()
        if patient.address_id != address.id:
            patient.address = address
            patient.save(update_fields=["address"])

    def validate(self, attrs):
        attrs = super().validate(attrs)
        creating = self.instance is None
        if creating and not (attrs.get("address_line_1") or "").strip():
            raise serializers.ValidationError(
                {"address_line_1": "Address is required."})
        dob = attrs.get("date_of_birth", getattr(self.instance, "date_of_birth", None))
        age = attrs.get("age", getattr(self.instance, "age", None))
        if dob is None and age is None:
            raise serializers.ValidationError(
                {"age": "Enter the patient's age or date of birth."})
        if creating and not attrs.get("gender"):
            raise serializers.ValidationError(
                {"gender": "Select the patient's gender (male / female)."})
        return attrs

    def validate_age(self, value):
        if value is not None and not 0 <= value <= 120:
            raise serializers.ValidationError("Age must be between 0 and 120.")
        return value

    def validate_doctor_phone(self, value):
        value = (value or "").strip()
        if value and not (value.isdigit() and 10 <= len(value) <= 15):
            raise serializers.ValidationError("Doctor phone must be 10 to 15 digits.")
        return value

    def create(self, validated_data):
        data = self._pop_address(validated_data)
        patient = super().create(validated_data)
        self._save_address(patient, data)
        return patient

    def update(self, instance, validated_data):
        data = self._pop_address(validated_data)
        patient = super().update(instance, validated_data)
        self._save_address(patient, data)
        return patient

    class Meta:
        model = Patient

        fields = [
            "id",
            "patient_name",
            "date_of_birth",
            "age",
            "gender",
            "gender_label",
            "relationship",
            "phone",
            "blood_group",
            "medical_condition",
            "allergies",
            "special_instructions",
            "doctor_name",
            "doctor_phone",
            "doctor_hospital",
            "is_primary",
            "address",
            "address_details",
            "address_data",
            *ADDRESS_FIELDS,
            "is_active",
            "created_at",
            "updated_at",
        ]

        read_only_fields = [
            "id",
            "address",
            "is_active",
            "created_at",
            "updated_at",
        ]

    def validate_date_of_birth(self, value):

        if value and value > date.today():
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