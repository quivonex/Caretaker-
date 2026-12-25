# ==========================================================
# Notification signals
#
# 1. Every saved Notification is pushed to the recipient (FCM).
# 2. Important events create a Notification automatically:
#      new care request      -> all admins
#      care request status   -> customer
#      new assignment        -> caretaker
#      assignment accepted / rejected -> admins
#      payment successful    -> customer + admins
#      new complaint         -> admins
# ==========================================================
import logging

from django.db import transaction
from django.db.models.signals import post_delete, post_save, pre_save
from django.dispatch import receiver

from apps.accounts.models import User
from apps.assignments.models import Assignment
from apps.care_requests.models import CareRequest
from apps.complaints.models import Complaint
from apps.documents.models import Document
from apps.payments.models import Payment
from apps.caretakers.models import CaretakerProfile

from . import push
from .models import Notification

logger = logging.getLogger(__name__)

ADMIN_ROLES = ["SUPER_ADMIN", "CARETAKER_ADMIN"]


def _label(value):
    return str(value or "").replace("_", " ").title()


def notify(recipient_ids, title, message, notification_type, reference_id=None):
    """Creates in-app notifications (each one is also pushed)."""
    try:
        Notification.objects.bulk_create([
            Notification(
                recipient_id=rid,
                title=title,
                message=message,
                notification_type=notification_type,
                reference_id=reference_id,
            )
            for rid in set(recipient_ids)
        ])
    except Exception:
        logger.exception("Could not create notifications")
        return

    # bulk_create skips post_save, so push here.
    for rid in set(recipient_ids):
        _push_after_commit(rid, title, message, {
            "type": notification_type,
            "reference_id": reference_id,
        })


def admin_ids():
    return list(
        User.objects.filter(role__in=ADMIN_ROLES, is_active=True)
        .values_list("id", flat=True)
    )


def super_admin_ids():
    return list(User.objects.filter(role="SUPER_ADMIN", is_active=True)
                .values_list("id", flat=True))


def concerned_admin_ids(*ids):
    return set(super_admin_ids()) | {i for i in ids if i}


def _push_after_commit(user_id, title, body, data):
    transaction.on_commit(
        lambda: push.send_in_background(user_id, title, body, data)
    )


# ---------- 1. Push every Notification ----------

@receiver(post_save, sender=Notification)
def push_notification(sender, instance, created, **kwargs):
    if not created or not instance.is_active:
        return
    _push_after_commit(instance.recipient_id, instance.title, instance.message, {
        "notification_id": instance.id,
        "type": instance.notification_type,
        "reference_id": instance.reference_id,
    })


# ---------- remember the old status before saving ----------

def _remember_status(sender, instance, **kwargs):
    instance._old_status = None
    if instance.pk:
        instance._old_status = (
            sender.objects.filter(pk=instance.pk)
            .values_list("status", flat=True).first()
        )


for _model in (CareRequest, Assignment, Payment, Complaint, Document):
    pre_save.connect(_remember_status, sender=_model,
                     dispatch_uid=f"old_status_{_model.__name__}")


def _status_changed(instance, created):
    return not created and instance._old_status != instance.status


def _remember_verification(sender, instance, **kwargs):
    instance._old_verification_status = None
    if instance.pk:
        instance._old_verification_status = (
            sender.objects.filter(pk=instance.pk)
            .values_list("verification_status", flat=True).first()
        )


pre_save.connect(_remember_verification, sender=CaretakerProfile,
                 dispatch_uid="old_verification_status")


# ---------- 2. Automatic notifications ----------

def request_label(cr):
    """Readable name of a care request, e.g. "Elder Care for Mrs Patil"."""
    try:
        return f"{cr.service.name} for {cr.patient.patient_name}"
    except Exception:
        return "your care request"


@receiver(post_save, sender=CareRequest)
def care_request_events(sender, instance, created, **kwargs):
    if created:
        recipients = (
            concerned_admin_ids(instance.handled_by_id)
            if instance.handled_by_id else admin_ids()
        )
        notify(recipients, "New care request",
               f"{request_label(instance)} is waiting for review.",
               "CARE_REQUEST", instance.id)
    elif _status_changed(instance, created):
        message = f"{request_label(instance)} is now {_label(instance.status)}."
        if instance._old_status == "ASSIGNED" and instance.status == "APPROVED":
            message = f"{request_label(instance)}: We are looking for another caretaker."
        notify([instance.customer_id], "Care request updated",
               message,
               "CARE_REQUEST", instance.id)


@receiver(post_save, sender=Assignment)
def assignment_events(sender, instance, created, **kwargs):
    if created:
        notify([instance.caretaker_id], "New job assigned",
               f"You have a new job: {request_label(instance.care_request)}. "
               f"Please accept or reject it.",
               "ASSIGNMENT", instance.id)
    elif _status_changed(instance, created) and instance.status in (
        "ACCEPTED", "REJECTED"
    ):
        notify(concerned_admin_ids(
            instance.care_request.handled_by_id),
               f"Assignment {_label(instance.status)}",
               f"{instance.caretaker.email} {instance.status.lower()} the "
               f"job {request_label(instance.care_request)}.",
               "ASSIGNMENT", instance.id)


@receiver(post_save, sender=Payment)
def payment_events(sender, instance, created, **kwargs):
    if instance.status == "SUCCESS" and (
        created or _status_changed(instance, created)
    ):
        notify([instance.customer_id], "Payment successful",
               f"We received your payment of Rs. {instance.amount}.",
               "PAYMENT", instance.id)
        notify(concerned_admin_ids(instance.paid_to_id), "Payment received",
               f"{instance.customer.email} paid Rs. {instance.amount}.",
               "PAYMENT", instance.id)
    elif _status_changed(instance, created) and instance.status == "REFUND_PENDING":
        notify([instance.customer_id], "Refund requested",
               "Your refund request has been received.", "PAYMENT", instance.id)
    elif _status_changed(instance, created) and instance.status == "REFUNDED":
        notify([instance.customer_id], "Refund finished",
               "Your refund has been completed.", "PAYMENT", instance.id)


@receiver(post_save, sender=Complaint)
def complaint_events(sender, instance, created, **kwargs):
    if created:
        caretaker_owner = None
        if instance.caretaker_id:
            caretaker_owner = (
                instance.caretaker.caretaker_profile.created_by_id
            )
        notify(concerned_admin_ids(
            instance.assigned_to_id,
            getattr(instance.assignment.care_request, "handled_by_id", None)
            if instance.assignment_id else None,
            getattr(instance.equipment_request.item, "owner_id", None)
            if instance.equipment_request_id else None,
            caretaker_owner,
        ), "New complaint",
               f"{(instance.raised_by or instance.customer).email} raised a complaint."
               if (instance.raised_by or instance.customer) else "New complaint raised.",
               "COMPLAINT", instance.id)
    elif _status_changed(instance, created):
        recipient = instance.raised_by_id or instance.customer_id
        if recipient:
            notify([recipient], "Complaint updated",
                   f"Your complaint is now {_label(instance.status)}.",
                   "COMPLAINT", instance.id)


@receiver(post_delete, sender=Assignment)
def assignment_removed(sender, instance, **kwargs):
    notify([instance.caretaker_id], "Offer removed",
           f"The offer for {request_label(instance.care_request)} was removed.",
           "ASSIGNMENT", instance.id)


@receiver(post_save, sender=Document)
def document_events(sender, instance, created, **kwargs):
    if created or not _status_changed(instance, created):
        return
    if instance.status in ("APPROVED", "REJECTED"):
        notify([instance.user_id],
               f"Document {_label(instance.status)}",
               f"Your document is now {_label(instance.status)}.",
               "SYSTEM", instance.id)


@receiver(post_save, sender=CaretakerProfile)
def caretaker_verification_events(sender, instance, created, **kwargs):
    if created or instance._old_verification_status == instance.verification_status:
        return
    if instance.verification_status in ("VERIFIED", "REJECTED"):
        notify([instance.user_id],
               f"Caretaker {_label(instance.verification_status)}",
               f"Your caretaker profile is {_label(instance.verification_status)}.",
               "SYSTEM", instance.id)
