from apps.common.params import read_id
# ==========================================================
# Razorpay payment APIs
#
# Flow (Customer mobile app):
#   1. POST /api/payments/razorpay/create-order/
#        { care_request_id } or { subscription_id }
#      -> server creates a PENDING Payment + Razorpay order and
#         returns key_id, order_id, amount for Razorpay Checkout.
#   2. App opens Razorpay Checkout with that order.
#   3. POST /api/payments/razorpay/verify/
#        { razorpay_order_id, razorpay_payment_id, razorpay_signature }
#      -> server checks the signature and marks the Payment SUCCESS.
#   4. POST /api/payments/razorpay/webhook/  (called by Razorpay)
#      -> backup in case the app closed before step 3.
# ==========================================================
import json
import uuid

from django.shortcuts import get_object_or_404

from rest_framework import status
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from apps.care_requests.models import CareRequest
from apps.subscriptions.models import CustomerSubscription

from . import razorpay_service as rzp
from .models import Payment
from .serializers import PaymentSerializer


def error(message, code=status.HTTP_400_BAD_REQUEST):
    return Response({"success": False, "message": message}, status=code)


# 1. CREATE RAZORPAY ORDER - CUSTOMER
from .targets import PaymentTargetError, resolve_target  # noqa: E402


class RazorpayCreateOrderAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if request.user.role != "CUSTOMER":
            return error("Only Customer can pay.", status.HTTP_403_FORBIDDEN)

        if not rzp.is_configured():
            return error(
                "Online payment is not available right now.",
                status.HTTP_503_SERVICE_UNAVAILABLE,
            )

        try:
            target, amount, description = resolve_target(request.user, request.data)
        except PaymentTargetError as exc:
            return error(str(exc))

        if amount <= 0:
            return error("Payment amount must be greater than zero.")

        # Care and catalog instruments are paid to the caretaker admin's
        # UPI, not through Razorpay.
        from .targets import upi_payee
        if "care_request" in target or upi_payee(target) is not None:
            return error(
                "Pay the caretaker admin by UPI (scan their QR code), then "
                "submit the UTR number: /api/payments/payee/ and /api/payments/upi/submit/."
            )

        payments = Payment.objects.filter(
            customer=request.user, is_active=True, **target
        )

        if payments.filter(status="SUCCESS").exists():
            return error("This has already been paid.")

        # Reuse an unpaid payment instead of creating duplicates.
        payment = (
            payments.filter(status="PENDING").first()
            or payments.filter(
                status="FAILED", gateway_order_id__isnull=False
            ).first()
        )

        if payment is None:
            payment = Payment.objects.create(
                customer=request.user,
                amount=amount,
                **target,
                payment_method="OTHER",
                status="PENDING",
                transaction_id=f"PAY-{uuid.uuid4().hex[:20].upper()}",
                notes="Razorpay online payment",
            )
        elif payment.status == "FAILED":
            payment.status = "PENDING"
            payment.save(update_fields=["status", "updated_at"])

        # A new order is needed if there is none or the price changed.
        if not payment.gateway_order_id or payment.amount != amount:
            payment.amount = amount
            payment.save(update_fields=["amount", "updated_at"])
            try:
                rzp.create_order(payment)
            except Exception:
                return error(
                    "Could not start the payment. Please try again.",
                    status.HTTP_502_BAD_GATEWAY,
                )

        user = request.user
        return Response({
            "success": True,
            "message": "Razorpay order created.",
            "data": {
                "payment_id": payment.id,
                "key_id": rzp.settings.RAZORPAY_KEY_ID,
                "order_id": payment.gateway_order_id,
                "amount": rzp.to_paise(payment.amount),
                "currency": rzp.settings.RAZORPAY_CURRENCY,
                "name": rzp.settings.RAZORPAY_DISPLAY_NAME,
                "description": description,
                "prefill": {
                    "name": user.get_full_name(),
                    "email": user.email,
                    "contact": user.phone or "",
                },
            },
        }, status=status.HTTP_201_CREATED)


# 2. VERIFY RAZORPAY PAYMENT - CUSTOMER (after Checkout success)
class RazorpayVerifyAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if request.user.role != "CUSTOMER":
            return error("Only Customer can pay.", status.HTTP_403_FORBIDDEN)

        order_id = read_id(request.data, "razorpay_order_id")
        gateway_payment_id = read_id(request.data, "razorpay_payment_id")
        signature = request.data.get("razorpay_signature")

        if not (order_id and gateway_payment_id and signature):
            return error(
                "razorpay_order_id, razorpay_payment_id and "
                "razorpay_signature are required."
            )

        payment = get_object_or_404(
            Payment,
            gateway_order_id=order_id,
            customer=request.user,
            is_active=True,
        )

        try:
            valid = rzp.signature_is_valid(order_id, gateway_payment_id, signature)
        except rzp.RazorpayNotConfigured as exc:
            return error(str(exc), status.HTTP_503_SERVICE_UNAVAILABLE)

        if not valid:
            return error("Payment verification failed.")

        payment = rzp.mark_paid(
            payment, gateway_payment_id, rzp.fetch_method(gateway_payment_id)
        )

        return Response({
            "success": True,
            "message": "Payment successful.",
            "data": PaymentSerializer(payment).data,
        }, status=status.HTTP_200_OK)


# 3. RAZORPAY WEBHOOK - called by Razorpay servers (no login)
class RazorpayWebhookAPIView(APIView):
    permission_classes = [AllowAny]
    authentication_classes = []
    throttle_classes = []

    def post(self, request):
        body = request.body.decode("utf-8")
        signature = request.headers.get("X-Razorpay-Signature", "")

        if not rzp.webhook_signature_is_valid(body, signature):
            return error("Invalid signature.")

        event = json.loads(body)
        name = event.get("event", "")
        entity = (
            event.get("payload", {}).get("payment", {}).get("entity", {})
        )
        order_id = entity.get("order_id")

        payment = Payment.objects.filter(
            gateway_order_id=order_id, is_active=True
        ).first() if order_id else None

        if payment is None and order_id and name in ("payment.captured", "order.paid"):
            # Commission paid by a caretaker admin.
            from .commission import mark_commissions_paid
            mark_commissions_paid(order_id, entity.get("id"))

        # Unknown orders are acknowledged so Razorpay stops retrying.
        if payment is not None:
            if name in ("payment.captured", "order.paid"):
                rzp.mark_paid(
                    payment,
                    entity.get("id"),
                    rzp.METHOD_MAP.get(entity.get("method"), "OTHER"),
                )
            elif name == "payment.failed":
                rzp.mark_failed(
                    payment, entity.get("id"),
                    entity.get("error_description", ""),
                )

        return Response({"success": True})
