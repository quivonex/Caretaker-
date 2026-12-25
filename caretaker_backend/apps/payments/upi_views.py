"""Customer pays the caretaker admin by UPI (QR code), no Razorpay.

  GET  /api/payments/payee/?care_request_id=  (or equipment_request_id=)
       -> who to pay, their UPI id / QR, the amount still due and a
          upi://pay link the app can show as a QR code.
  POST /api/payments/upi/submit/  {care_request | equipment_request,
       amount, utr_number, screenshot}
       -> Payment(method UPI, status PENDING, paid_to = admin).
  The admin checks their bank / UPI app and confirms it with
  /api/payments/verify/ (SUCCESS / FAILED)."""
import uuid
from decimal import Decimal, InvalidOperation

from django.db import IntegrityError, transaction
from django.shortcuts import get_object_or_404
from rest_framework import status
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from apps.care_requests.models import CareRequest
from apps.common.params import read_decimal, read_id, read_text
from apps.equipment.models import EquipmentRequest

from .models import Payment
from .serializers import PaymentSerializer
from .status import payment_info
from .targets import care_request_amount, equipment_amount
from .upi import payee_details, upi_pay_link
from apps.common.uploads import UploadValidationError, validate_upload


def _fail(message, code=status.HTTP_400_BAD_REQUEST):
    return Response({"success": False, "message": message}, status=code)


class TargetError(Exception):
    pass


def resolve_upi_target(user, params, lock=False):
    """Returns (payment_fields, payee_user, amount_due, label)."""
    cr_id = (read_id(params, "care_request_id", required=False)
             or read_id(params, "care_request", required=False))
    eq_id = (read_id(params, "equipment_request_id", required=False)
             or read_id(params, "equipment_request", required=False))
    if bool(cr_id) == bool(eq_id):
        raise TargetError("Send care_request_id or equipment_request_id.")
    if cr_id:
        crs = CareRequest.objects.select_related(
            "service", "patient", "care_center", "handled_by")
        if lock:
            crs = crs.select_for_update()
        cr = get_object_or_404(crs, id=cr_id, customer=user)
        if cr.status in ("CANCELLED", "REJECTED", "PENDING", "REVIEWING"):
            raise TargetError("You can pay after a caretaker admin accepts this request.")
        if not cr.handled_by_id:
            raise TargetError("No caretaker admin has taken this request yet.")
        return ({"care_request": cr}, cr.handled_by, care_request_amount(cr),
                f"Care request #{cr.id}")
    eqs = EquipmentRequest.objects.select_related("item__owner")
    if lock:
        eqs = eqs.select_for_update()
    eq = get_object_or_404(eqs, id=eq_id, customer=user)
    if not eq.item_id:
        raise TargetError("Pay this instrument request online (Razorpay).")
    if not eq.item.owner.is_active:
        raise TargetError("This instrument's owner is not active.")
    if eq.status not in ("APPROVED", "DELIVERED", "RETURNED"):
        raise TargetError("You can pay after the seller approves this request.")
    return ({"equipment_request": eq}, eq.item.owner, equipment_amount(eq),
            f"Instrument {eq.request_number}")


def _params(request):
    return request.query_params if request.method == "GET" else request.data


class PayeeAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        if request.user.role != "CUSTOMER":
            return _fail("Only Customer.", status.HTTP_403_FORBIDDEN)
        try:
            target, payee, amount, label = resolve_upi_target(request.user, _params(request))
        except TargetError as exc:
            return _fail(str(exc))
        info = payment_info(Payment.objects.filter(**target), amount)
        balance = Decimal(info["amount_balance"]) - Decimal(info["amount_pending_verification"])
        balance = max(balance, Decimal("0"))
        details = payee_details(payee, request)
        return Response({"success": True, "data": {
            **details,
            "amount": str(amount),
            "amount_due_now": str(balance.quantize(Decimal("0.01"))),
            **info,
            "upi_link": upi_pay_link(details["upi_id"], details["payee_name"], balance, label)
            if balance > 0 else None,
            "note": label,
        }})

    post = get


class SubmitUpiPaymentAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if request.user.role != "CUSTOMER":
            return _fail("Only Customer.", status.HTTP_403_FORBIDDEN)
        try:
            with transaction.atomic():
                target, payee, amount_total, _ = resolve_upi_target(
                    request.user, request.data, lock=True)
                utr = read_text(request.data, "utr_number", max_length=30)
                if not (utr.isalnum() and 6 <= len(utr) <= 30):
                    return _fail("Enter the UTR / UPI reference number from your UPI app.")
                if Payment.objects.filter(utr_key=utr.upper()).exclude(
                        status="FAILED").exists():
                    return _fail("This UTR number was already submitted.")

                info = payment_info(Payment.objects.filter(**target), amount_total)
                balance = Decimal(info["amount_balance"]) - Decimal(
                    info["amount_pending_verification"])
                if balance <= 0:
                    return _fail("Nothing is due. Wait for the admin to confirm your earlier payment."
                                 if Decimal(info["amount_pending_verification"]) > 0
                                 else "This has already been paid.")
                amount = read_decimal(request.data, "amount", required=False,
                                      max_digits=10, decimal_places=2)
                if amount is None:
                    amount = balance
                if amount <= 0 or amount > balance:
                    return _fail(f"Amount must be between 1 and {balance}.")

                screenshot = request.FILES.get("screenshot")
                if screenshot:
                    try:
                        validate_upload(screenshot, "photo")
                    except UploadValidationError as exc:
                        return _fail(str(exc))

                payment = Payment.objects.create(
                    customer=request.user, amount=amount, payment_method="UPI",
                    status="PENDING", paid_to=payee, utr_number=utr,
                    payment_screenshot=screenshot,
                    transaction_id=f"UPI-{uuid.uuid4().hex[:20].upper()}",
                    notes=request.data.get("notes") or "UPI payment to caretaker admin",
                    **target)
        except TargetError as exc:
            return _fail(str(exc))
        except IntegrityError:
            return _fail("This UTR number was already submitted.")
        from apps.notifications.signals import notify
        notify([payee.id], "Payment to confirm",
               f"{request.user.get_full_name() or request.user.email} paid Rs. {amount} "
               f"by UPI (UTR {utr}). Please check and confirm.", "PAYMENT", payment.id)
        return Response({"success": True,
                         "message": "Payment sent for confirmation.",
                         "data": PaymentSerializer(payment, context={"request": request}).data},
                        status=status.HTTP_201_CREATED)


class ReceivedPaymentsAPIView(APIView):
    """Caretaker admin: payments customers made to me. Filter: status."""
    permission_classes = [IsAuthenticated]

    def get(self, request):
        if request.user.role not in ("CARETAKER_ADMIN", "SUPER_ADMIN"):
            return _fail("Only Admin.", status.HTTP_403_FORBIDDEN)
        qs = Payment.objects.filter(is_active=True, paid_to=request.user).select_related(
            "customer", "care_request", "equipment_request")
        p = _params(request)
        if p.get("status"):
            qs = qs.filter(status=str(p["status"]).upper())
        return Response({"success": True, "count": qs.count(),
                         "data": PaymentSerializer(qs, many=True,
                                                   context={"request": request}).data})

    post = get
