"""What a customer pays for: exactly one of a care request, a
subscription or an (admin-quoted) instrument request."""
from decimal import Decimal

from django.shortcuts import get_object_or_404

from apps.care_requests.models import CareRequest
from apps.equipment.models import EquipmentRequest
from apps.subscriptions.models import CustomerSubscription
from apps.common.params import read_id


class PaymentTargetError(Exception):
    pass


def calculate_care_request_amount(care_request):
    """Home care: service price x days. Care center: the center's daily
    rate x days (or monthly rate x months for a MONTHLY booking)."""
    days = max(int(getattr(care_request, "duration_days", 1) or 1), 1)
    if getattr(care_request, "care_location", "HOME") == "CENTER" and care_request.care_center_id:
        amount = care_request.care_center.stay_amount(days, care_request.care_basis)
        if amount is not None:
            return amount
    return (care_request.service.price * Decimal(days)).quantize(Decimal("0.01"))


def care_request_amount(care_request):
    """Use the amount agreed when the booking was made."""
    if care_request.agreed_amount is not None:
        return care_request.agreed_amount
    return calculate_care_request_amount(care_request)


def equipment_amount(eq):
    """Catalog price for an instrument request, else the admin's quote."""
    if eq.total_amount is not None:
        return eq.total_amount
    return eq.quoted_amount


def resolve_target(user, data):
    """Returns (fields_for_Payment, amount, description)."""
    ids = {
        "care_request": read_id(data, "care_request_id", required=False),
        "subscription": read_id(data, "subscription_id", required=False),
        "equipment_request": read_id(data, "equipment_request_id", required=False),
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
        if cr.status in ["PENDING", "REVIEWING", "CANCELLED", "REJECTED"]:
            raise PaymentTargetError("This care request cannot be paid.")
        return ({"care_request": cr}, care_request_amount(cr),
                f"{cr.service.name} - {cr.patient.patient_name}")
    
    if kind == "subscription":
        sub = get_object_or_404(CustomerSubscription, id=ids[kind], customer=user)
        if sub.status != "PENDING":
            raise PaymentTargetError("Only pending subscriptions can be paid.")
        return ({"subscription": sub}, sub.price if sub.price is not None else sub.plan.price,
                f"Subscription: {sub.plan.name}")

    eq = get_object_or_404(EquipmentRequest, id=ids[kind], customer=user)
    if eq.item_id and not eq.item.owner.is_active:
        raise PaymentTargetError("This instrument's owner is not active.")
    amount = equipment_amount(eq)
    if eq.status not in ["APPROVED", "DELIVERED"] or not amount:
        raise PaymentTargetError(
            "This instrument request can be paid after the admin approves "
            "it and sets the amount."
        )
    return ({"equipment_request": eq}, amount,
            f"Instrument: {eq.equipment_name}")


def upi_payee(target):
    """The caretaker admin who receives a care / catalog-instrument
    payment directly (UPI), or None when the platform collects it."""
    cr = target.get("care_request")
    if cr is not None:
        return cr.handled_by
    eq = target.get("equipment_request")
    if eq is not None and eq.item_id:
        return eq.item.owner
    return None
