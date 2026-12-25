
from rest_framework import serializers
from apps.common.media import sign_file_data
from apps.accounts.phones import normalize_phone
from apps.accounts.models import User
from .models import CaretakerProfile

# Caretakers must be between these ages (from date_of_birth).
CARETAKER_MIN_AGE = 18
CARETAKER_MAX_AGE = 45


def mask_aadhaar(value):
    return f"XXXX XXXX {value[-4:]}" if value else value


class CaretakerProfileSerializer(serializers.ModelSerializer):
    user_email = serializers.EmailField(source="user.email", read_only=True)
    user_name = serializers.CharField(source="user.get_full_name", read_only=True)
    created_by_email = serializers.EmailField(
        source="created_by.email", read_only=True, default=None)
    first_name = serializers.CharField(source="user.first_name", read_only=True)
    last_name = serializers.CharField(source="user.last_name", read_only=True)
    phone = serializers.CharField(source="user.phone", read_only=True)
    age = serializers.IntegerField(read_only=True)
    gender_label = serializers.CharField(source="get_gender_display", read_only=True)
    verification_status_label = serializers.CharField(
        source="get_verification_status_display", read_only=True)
    has_police_certificate = serializers.SerializerMethodField()
    # Accepts "1234 5678 9012"; stored as 12 digits.
    aadhaar_number = serializers.CharField(
        max_length=20, required=False, allow_blank=True)
    addiction_status = serializers.SerializerMethodField()

    def get_has_police_certificate(self, obj):
        return bool(obj.police_certificate)

    def get_addiction_status(self, obj):
        return "ADDICT" if obj.is_addicted else "NON_ADDICT"

    def to_representation(self, instance):
        data = super().to_representation(instance)
        data = sign_file_data(
            data, instance,
            ["profile_photo", "upi_qr", "police_certificate"])
        # Sensitive profile fields are shown only to admins and to the
        # caretaker themself. Keep the keys so existing apps can read them.
        request = self.context.get("request")
        user = getattr(request, "user", None)
        role = getattr(user, "role", None)
        if role not in ("SUPER_ADMIN", "CARETAKER_ADMIN") and not (
                user is not None and user.id == instance.user_id):
            for f in (
                "bank_account_number", "bank_ifsc", "bank_name",
                "bank_account_holder", "date_of_birth", "address",
                "aadhaar_number", "police_certificate",
                "police_certificate_number",
            ):
                data[f] = None
        return data

    class Meta:
        model = CaretakerProfile
        fields = [
            "id",
            "user",
            "user_email",
            "user_name",
            "first_name",
            "last_name",
            "phone",
            "employee_code",
            "date_of_birth",
            "age",
            "gender",
            "gender_label",
            "profile_photo",
            "address",
            "state",
            "district",
            "taluka",
            "village",
            "pincode",
            "qualification",
            "experience_years",
            "skills",
            "languages",
            "emergency_contact_name",
            "emergency_contact_number",
            "joining_date",
            "bank_account_holder",
            "bank_name",
            "bank_account_number",
            "bank_ifsc",
            "upi_id",
            "upi_qr",
            "aadhaar_number",
            "police_certificate",
            "police_certificate_number",
            "has_police_certificate",
            "is_addicted",
            "addiction_status",
            "verification_status",
            "verification_status_label",
            "created_by",
            "created_by_email",
            "is_active",
            "created_at",
            "updated_at",
        ]
        read_only_fields = [
            "id",
            "verification_status",
            "created_by",
            "created_at",
            "updated_at",
        ]

    def validate_user(self, value):
        if value.role != "CARETAKER":
            raise serializers.ValidationError(
                "Selected user must have CARETAKER role."
            )

        if CaretakerProfile.objects.filter(user=value).exists():
            raise serializers.ValidationError(
                "Caretaker profile already exists for this user."
            )

        return value

    def validate_bank_ifsc(self, value):
        import re
        value = (value or "").strip().upper()
        if value and not re.fullmatch(r"[A-Z]{4}0[A-Z0-9]{6}", value):
            raise serializers.ValidationError("Enter a valid IFSC code (e.g. SBIN0001234).")
        return value

    def validate_upi_id(self, value):
        import re
        value = (value or "").strip().lower()
        if value and not re.fullmatch(r"[a-z0-9.\-_]{2,256}@[a-z][a-z0-9]{1,64}", value):
            raise serializers.ValidationError("Enter a valid UPI ID (e.g. name@okaxis).")
        return value

    def validate_bank_account_number(self, value):
        value = (value or "").replace(" ", "")
        if value and not (value.isdigit() and 9 <= len(value) <= 18):
            raise serializers.ValidationError("Account number must be 9 to 18 digits.")
        return value

    def validate_date_of_birth(self, value):
        if value:
            from datetime import date
            today = date.today()
            age = today.year - value.year - ((today.month, today.day) < (value.month, value.day))
            if not CARETAKER_MIN_AGE <= age <= CARETAKER_MAX_AGE:
                raise serializers.ValidationError(
                    f"Caretaker age must be between {CARETAKER_MIN_AGE} and "
                    f"{CARETAKER_MAX_AGE} years (now {age}).")
        return value

    def validate_aadhaar_number(self, value):
        value = (value or "").replace(" ", "").replace("-", "")
        if not value:
            return None
        if value and not (value.isdigit() and len(value) == 12):
            raise serializers.ValidationError("Aadhaar number must be 12 digits.")
        if value and CaretakerProfile.objects.filter(aadhaar_number=value).exclude(
                pk=getattr(self.instance, "pk", None)).exists():
            raise serializers.ValidationError("This Aadhaar number is already registered.")
        return value

    def validate_police_certificate(self, value):
        if value:
            name = (getattr(value, "name", "") or "").lower()
            if not name.endswith((".pdf", ".jpg", ".jpeg", ".png", ".webp")):
                raise serializers.ValidationError("Upload a PDF or image.")
            if getattr(value, "size", 0) > 5 * 1024 * 1024:
                raise serializers.ValidationError("File must be under 5 MB.")
        return value

    def validate_pincode(self, value):
        if value and (len(value) != 6 or not value.isdigit()):
            raise serializers.ValidationError(
                "Pincode must contain exactly 6 digits."
            )
        return value

    def validate(self, attrs):
        state = attrs.get("state", getattr(self.instance, "state", None))
        district = attrs.get("district", getattr(self.instance, "district", None))
        taluka = attrs.get("taluka", getattr(self.instance, "taluka", None))
        village = attrs.get("village", getattr(self.instance, "village", None))

        if district and state and district.state_id != state.id:
            raise serializers.ValidationError(
                {"district": "District does not belong to selected state."}
            )

        if taluka and district and taluka.district_id != district.id:
            raise serializers.ValidationError(
                {"taluka": "Taluka does not belong to selected district."}
            )

        if village and district and village.district_id != district.id:
            raise serializers.ValidationError(
                {"village": "Village does not belong to selected district."}
            )

        if village and taluka and village.taluka_id != taluka.id:
            raise serializers.ValidationError(
                {"village": "Village does not belong to selected taluka."}
            )

        return attrs


# ==========================================================
# SERIALIZER: Create Caretaker Account (login + profile)
# USED BY: Caretaker Admin (mobile app) / Super Admin Panel
# PURPOSE: Validate the login details of a new caretaker.
#          Profile fields are validated by CaretakerProfileSerializer.
# ==========================================================
class CreateCaretakerAccountSerializer(serializers.Serializer):
    email = serializers.EmailField()
    password = serializers.CharField(write_only=True, min_length=8)
    first_name = serializers.CharField(max_length=150)
    last_name = serializers.CharField(
        max_length=150, required=False, allow_blank=True
    )
    phone = serializers.CharField(
        max_length=15, required=False, allow_blank=True
    )
    # Left empty, the next code (CT-0001, CT-0002 ...) is given automatically.
    employee_code = serializers.CharField(
        max_length=50, required=False, allow_blank=True
    )

    def validate_email(self, value):
        if User.objects.filter(email__iexact=value).exists():
            raise serializers.ValidationError(
                "This email is already registered."
            )
        return value.lower()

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

    def validate_employee_code(self, value):
        value = (value or "").strip()
        if value and CaretakerProfile.objects.filter(employee_code=value).exists():
            raise serializers.ValidationError(
                "Employee code already exists."
            )
        return value


def next_employee_code():
    """Next free code in the CT-0001 series."""
    import re
    highest = 0
    for code in CaretakerProfile.objects.filter(
        employee_code__istartswith="CT-"
    ).values_list("employee_code", flat=True):
        match = re.fullmatch(r"CT-(\d+)", code.upper())
        if match:
            highest = max(highest, int(match.group(1)))
    number = highest + 1
    while CaretakerProfile.objects.filter(employee_code=f"CT-{number:04d}").exists():
        number += 1
    return f"CT-{number:04d}"
