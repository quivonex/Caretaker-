"""What a customer pays for: exactly one of a care request, a
subscription or an (admin-quoted) instrument request."""
from decimal import Decimal

from django.shortcuts import get_object_or_404

from apps.care_requests.models import CareRequest
from apps.equipment.models import EquipmentRequest
from apps.subscriptions.models import CustomerSubscription


class PaymentTargetError(Exception):
    pass


def care_request_amount(care_request):
    days = max(int(getattr(care_request, "duration_days", 1) or 1), 1)
    return (care_request.service.price * Decimal(days)).quantize(Decimal("0.01"))


def resolve_target(user, data):
    """Returns (fields_for_Payment, amount, description)."""
    ids = {
        "care_request": data.get("care_request_id"),
        "subscription": data.get("subscription_id"),
        "equipment_request": data.get("equipment_request_id"),
    }
    given = [k for k, v in ids.items() if v]
    if len(given) != 1:
        raise PaymentTargetError(
            "Provide exactly one of care_request_id, subscription_id "
            "or equipment_request_id."
        )
    kind = given[0]

    if kind == "care_request":
        cr = get_object_or_404(CareRequest, id=ids[kind], customer=user)
        if cr.status in ["CANCELLED", "REJECTED"]:
            raise PaymentTargetError("This care request cannot be paid.")
        return ({"care_request": cr}, care_request_amount(cr),
                f"{cr.service.name} - {cr.patient.patient_name}")

    if kind == "subscription":
        sub = get_object_or_404(CustomerSubscription, id=ids[kind], customer=user)
        if sub.status != "PENDING":
            raise PaymentTargetError("Only pending subscriptions can be paid.")
        return ({"subscription": sub}, sub.plan.price,
                f"Subscription: {sub.plan.name}")

    eq = get_object_or_404(EquipmentRequest, id=ids[kind], customer=user)
    if eq.status not in ["APPROVED", "DELIVERED"] or not eq.quoted_amount:
        raise PaymentTargetError(
            "This instrument request can be paid after the admin approves "
            "it and sets the amount."
        )
    return ({"equipment_request": eq}, eq.quoted_amount,
            f"Instrument: {eq.equipment_name}")
