"""Every successful payment gets an invoice automatically, so the
customer can download it straight away (cash/UPI verified by admin,
or Razorpay)."""
import logging

from django.db import IntegrityError, transaction
from django.db.models.signals import post_save
from django.dispatch import receiver
from django.utils import timezone

from apps.payments.models import Payment

from .models import Invoice

logger = logging.getLogger(__name__)


def describe(payment):
    if payment.care_request_id:
        cr = payment.care_request
        return f"Care service: {cr.service.name} ({cr.patient.patient_name})"
    if payment.subscription_id:
        return f"Subscription plan: {payment.subscription.plan.name}"
    if getattr(payment, "equipment_request_id", None):
        eq = payment.equipment_request
        return f"Instrument: {eq.equipment_name} x{eq.quantity}"
    return "Payment"


def ensure_invoice(payment):
    if payment.status != "SUCCESS":
        return None
    existing = Invoice.objects.filter(payment=payment).first()
    if existing:
        return existing
    try:
        with transaction.atomic():
            return Invoice.objects.create(
                invoice_number=(
                    f"INV-{timezone.now():%Y%m%d}-{payment.id:06d}"
                ),
                payment=payment,
                customer=payment.customer,
                subtotal=payment.amount,
                total_amount=payment.amount,
                description=describe(payment),
                status="GENERATED",
            )
    except IntegrityError:
        return Invoice.objects.filter(payment=payment).first()


@receiver(post_save, sender=Payment, dispatch_uid="auto_invoice_on_payment")
def auto_invoice(sender, instance, **kwargs):
    if instance.status != "SUCCESS":
        return
    try:
        ensure_invoice(instance)
    except Exception:
        logger.exception("Could not auto-generate invoice for payment %s", instance.id)
