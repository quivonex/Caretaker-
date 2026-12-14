# ==========================================================
# Razorpay helpers
# Keys come from .env:
#   RAZORPAY_KEY_ID, RAZORPAY_KEY_SECRET, RAZORPAY_WEBHOOK_SECRET
# ==========================================================
from decimal import Decimal

import razorpay
from django.conf import settings
from django.db import transaction
from django.utils import timezone

from .models import Payment


# Razorpay "method" -> our Payment.payment_method
METHOD_MAP = {
    "upi": "UPI",
    "card": "CARD",
    "netbanking": "NET_BANKING",
    "wallet": "WALLET",
}


class RazorpayNotConfigured(Exception):
    pass


def is_configured():
    return bool(settings.RAZORPAY_KEY_ID and settings.RAZORPAY_KEY_SECRET)


def get_client():
    if not is_configured():
        raise RazorpayNotConfigured(
            "Razorpay keys are not set on the server."
        )
    return razorpay.Client(
        auth=(settings.RAZORPAY_KEY_ID, settings.RAZORPAY_KEY_SECRET)
    )


def to_paise(amount):
    """Rupees (Decimal) -> paise (int). Razorpay works in paise."""
    return int((Decimal(amount) * 100).quantize(Decimal("1")))


def create_order(payment):
    """Creates a Razorpay order for a Payment and stores its id."""
    order = get_client().order.create(data={
        "amount": to_paise(payment.amount),
        "currency": settings.RAZORPAY_CURRENCY,
        "receipt": payment.transaction_id,
        "notes": {
            "payment_id": str(payment.id),
            "customer_email": payment.customer.email,
        },
    })
    payment.gateway_order_id = order["id"]
    payment.save(update_fields=["gateway_order_id", "updated_at"])
    return order


def signature_is_valid(order_id, payment_id, signature):
    try:
        get_client().utility.verify_payment_signature({
            "razorpay_order_id": order_id,
            "razorpay_payment_id": payment_id,
            "razorpay_signature": signature,
        })
        return True
    except razorpay.errors.SignatureVerificationError:
        return False


def webhook_signature_is_valid(body, signature):
    secret = settings.RAZORPAY_WEBHOOK_SECRET
    if not secret or not signature:
        return False
    try:
        get_client().utility.verify_webhook_signature(
            body, signature, secret
        )
        return True
    except razorpay.errors.SignatureVerificationError:
        return False


def fetch_method(gateway_payment_id):
    """Best effort: which method (UPI/card/...) the customer used."""
    try:
        data = get_client().payment.fetch(gateway_payment_id)
        return METHOD_MAP.get(data.get("method"), "OTHER")
    except Exception:
        return "OTHER"


def mark_paid(payment, gateway_payment_id, method=None):
    """
    Marks a Razorpay payment as SUCCESS (safe to call twice:
    from the app and again from the webhook).
    """
    with transaction.atomic():
        payment = Payment.objects.select_for_update().get(pk=payment.pk)

        if payment.status == "SUCCESS":
            return payment

        payment.status = "SUCCESS"
        payment.gateway_payment_id = gateway_payment_id
        payment.verification_reference = gateway_payment_id
        payment.verified_at = timezone.now()
        if method:
            payment.payment_method = method
        payment.save()

        if payment.subscription and payment.subscription.status == "PENDING":
            subscription = payment.subscription
            subscription.status = "ACTIVE"
            subscription.save(update_fields=["status", "updated_at"])

    return payment


def mark_failed(payment, gateway_payment_id, reason=""):
    if payment.status != "PENDING":
        return payment
    payment.status = "FAILED"
    payment.gateway_payment_id = gateway_payment_id
    if reason:
        payment.notes = f"{payment.notes or ''}\nRazorpay: {reason}".strip()
    payment.save()
    return payment
