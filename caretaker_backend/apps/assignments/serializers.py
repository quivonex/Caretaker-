from rest_framework import serializers
from apps.common.media import signed_media_url
from .models import Assignment


def mask_phone(phone):
    """9876543210 -> 98********. The caretaker sees the full number only
    after accepting the job."""
    phone = str(phone or "")
    if not phone:
        return phone
    return phone[:2] + "*" * max(len(phone) - 2, 0)


def mask_name(name):
    name = str(name or "").strip()
    return (name[0] + "****") if name else name


def caretaker_card(user, request=None):
    """What a customer sees about a caretaker who was sent to them."""
    from django.db.models import Avg
    from apps.ratings.models import Rating

    p = getattr(user, "caretaker_profile", None)
    photo = None
    if p is not None and p.profile_photo:
        photo = p.profile_photo.url
        photo = signed_media_url(photo, p.profile_photo.name)
        if request is not None:
            photo = request.build_absolute_uri(photo)
    prefetched = getattr(user, "_active_ratings", None)
    if prefetched is not None:
        values = [row.rating for row in prefetched]
        avg = sum(values) / len(values) if values else None
    else:
        avg = Rating.objects.filter(
            caretaker=user, is_active=True).aggregate(a=Avg("rating"))["a"]
    return {
        "id": user.id,
        "name": user.get_full_name() or user.email,
        "phone": user.phone,
        "photo": photo,
        "gender": getattr(p, "gender", None),
        "age": getattr(p, "age", None),
        "experience_years": getattr(p, "experience_years", None),
        "qualification": getattr(p, "qualification", None),
        "languages": getattr(p, "languages", None),
        "skills": getattr(p, "skills", None),
        "verification_status": getattr(p, "verification_status", None),
        "is_addicted": getattr(p, "is_addicted", None),
        "has_police_certificate": bool(getattr(p, "police_certificate", None)),
        "avg_rating": round(avg, 1) if avg else None,
    }


class AssignmentSerializer(serializers.ModelSerializer):

    caretaker_email = serializers.EmailField(
        source="caretaker.email",
        read_only=True
    )

    care_request_id = serializers.IntegerField(
        source="care_request.id",
        read_only=True
    )

    # Request details the caretaker needs before accepting / visiting.
    patient_name = serializers.CharField(
        source="care_request.patient.patient_name", read_only=True)
    service_name = serializers.CharField(
        source="care_request.service.name", read_only=True)
    medical_condition = serializers.CharField(
        source="care_request.medical_condition", read_only=True)
    preferred_date = serializers.DateField(
        source="care_request.preferred_date", read_only=True)
    preferred_time = serializers.TimeField(
        source="care_request.preferred_time", read_only=True)
    duration_days = serializers.IntegerField(
        source="care_request.duration_days", read_only=True)
    customer_name = serializers.SerializerMethodField()
    customer_phone = serializers.SerializerMethodField()
    visit_address = serializers.SerializerMethodField()
    caretaker_name = serializers.SerializerMethodField()
    status_label = serializers.CharField(
        source="get_status_display", read_only=True)
    can_respond = serializers.SerializerMethodField()
    work_status_label = serializers.CharField(
        source="get_work_status_display", read_only=True)

    # New booking details.
    care_basis = serializers.CharField(source="care_request.care_basis", read_only=True)
    time_from = serializers.TimeField(source="care_request.time_from", read_only=True)
    time_to = serializers.TimeField(source="care_request.time_to", read_only=True)
    care_location = serializers.CharField(source="care_request.care_location", read_only=True)
    care_center_name = serializers.CharField(
        source="care_request.care_center.name", read_only=True, default=None)
    accommodation_by = serializers.CharField(
        source="care_request.accommodation_by", read_only=True)
    meals_by = serializers.CharField(source="care_request.meals_by", read_only=True)
    patient_age = serializers.SerializerMethodField()
    patient_gender = serializers.CharField(
        source="care_request.patient.gender", read_only=True)
    doctor_name = serializers.CharField(
        source="care_request.patient.doctor_name", read_only=True)
    doctor_phone = serializers.CharField(
        source="care_request.patient.doctor_phone", read_only=True)
    customer_decision_label = serializers.CharField(
        source="get_customer_decision_display", read_only=True)
    contact_visible = serializers.SerializerMethodField()
    caretaker_profile = serializers.SerializerMethodField()
    payout_status = serializers.SerializerMethodField()

    def get_patient_age(self, obj):
        return obj.care_request.patient.current_age

    def _viewer_role(self):
        request = self.context.get("request")
        return getattr(getattr(request, "user", None), "role", None)

    def get_contact_visible(self, obj):
        # Admins and the customer always see it; a caretaker only after
        # accepting the job.
        if self._viewer_role() in ("SUPER_ADMIN", "CARETAKER_ADMIN", "CUSTOMER"):
            return True
        return obj.status in ("ACCEPTED", "COMPLETED")

    def get_caretaker_profile(self, obj):
        if self._viewer_role() == "CARETAKER":
            return None
        return caretaker_card(obj.caretaker, self.context.get("request"))

    def get_payout_status(self, obj):
        payout = getattr(obj, "payout", None) if obj.status == "COMPLETED" else None
        return payout.status if payout else None

    def to_representation(self, instance):
        data = super().to_representation(instance)
        if not data.get("contact_visible"):
            data["customer_phone"] = mask_phone(data.get("customer_phone"))
            data["customer_name"] = mask_name(data.get("customer_name"))
            a = instance.care_request.address
            # Only the area until the job is accepted.
            data["visit_address"] = ", ".join(
                x for x in [a.city, a.pincode] if x) if a else None
        return data

    def get_customer_name(self, obj):
        a = obj.care_request.address
        return a.full_name if a else obj.care_request.customer.get_full_name()

    def get_customer_phone(self, obj):
        a = obj.care_request.address
        return (a.phone if a else None) or obj.care_request.customer.phone

    def get_visit_address(self, obj):
        a = obj.care_request.address
        if not a:
            return None
        return ", ".join(x for x in [
            a.address_line_1, a.address_line_2, a.landmark,
            a.city, a.state, a.pincode] if x)

    def get_caretaker_name(self, obj):
        return obj.caretaker.get_full_name() or obj.caretaker.email

    def get_can_respond(self, obj):
        return obj.status == "ASSIGNED"

    class Meta:
        model = Assignment
        fields = [
            "id",
            "care_request",
            "care_request_id",
            "caretaker",
            "caretaker_email",
            "caretaker_name",
            "patient_name",
            "service_name",
            "medical_condition",
            "preferred_date",
            "preferred_time",
            "duration_days",
            "customer_name",
            "customer_phone",
            "visit_address",
            "status_label",
            "work_status",
            "work_status_label",
            "work_notes",
            "work_updated_at",
            "care_basis",
            "time_from",
            "time_to",
            "care_location",
            "care_center_name",
            "accommodation_by",
            "meals_by",
            "patient_age",
            "patient_gender",
            "doctor_name",
            "doctor_phone",
            "contact_visible",
            "customer_decision",
            "customer_decision_label",
            "customer_decision_at",
            "customer_remarks",
            "caretaker_profile",
            "payout_status",
            "can_respond",
            "assigned_by",
            "status",
            "admin_notes",
            "caretaker_remarks",
            "assigned_at",
            "responded_at",
            "updated_at",
            "is_active",
        ]

        read_only_fields = [
            "id",
            "assigned_by",
            "status",
            "work_status",
            "work_updated_at",
            "customer_decision",
            "customer_decision_at",
            "customer_remarks",
            "assigned_at",
            "responded_at",
            "updated_at",
            # Form posts without is_active would save False; use delete/.
            "is_active",
        ]