import uuid

from django.db import IntegrityError, transaction
from django.shortcuts import get_object_or_404
from django.utils import timezone

from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework.permissions import IsAuthenticated
from rest_framework import status

from apps.care_requests.models import CareRequest
from apps.caretakers.team import own_payments
from apps.subscriptions.models import CustomerSubscription

from .models import Payment
from .targets import PaymentTargetError, resolve_target
from .serializers import PaymentSerializer


from apps.common.dates import kolkata_day_bounds
from apps.common.params import read_date, read_id, read_text
from apps.common.pagination import paginate
def is_admin(user):
    return user.role in ["SUPER_ADMIN", "CARETAKER_ADMIN"]


# 1. CREATE PAYMENT - CUSTOMER
class CreatePaymentAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        if request.user.role != "CUSTOMER":
            return Response({
                "success": False,
                "message": "Only Customer can create payment."
            }, status=status.HTTP_403_FORBIDDEN)

        payment_method = request.data.get("payment_method", "OTHER")

        valid_methods = [
            choice[0] for choice in Payment.PAYMENT_METHOD_CHOICES
        ]

        if payment_method not in valid_methods:
            return Response({
                "success": False,
                "message": "Invalid payment_method.",
                "valid_methods": valid_methods
            }, status=status.HTTP_400_BAD_REQUEST)

        try:
            target, amount, _ = resolve_target(request.user, request.data)
        except PaymentTargetError as exc:
            return Response({
                "success": False,
                "message": str(exc)
            }, status=status.HTTP_400_BAD_REQUEST)

        if amount <= 0:
            return Response({
                "success": False,
                "message": "Payment amount must be greater than zero."
            }, status=status.HTTP_400_BAD_REQUEST)

        if Payment.objects.filter(
            customer=request.user, is_active=True,
            status__in=["PENDING", "SUCCESS"], **target
        ).exists():
            return Response({
                "success": False,
                "message": "A pending or successful payment already exists for this."
            }, status=status.HTTP_400_BAD_REQUEST)

        from .targets import upi_payee
        payment = Payment.objects.create(
            customer=request.user,
            amount=amount,
            payment_method=payment_method,
            paid_to=upi_payee(target),
            **target,
            status="PENDING",
            notes=request.data.get("notes"),
            transaction_id=f"PAY-{uuid.uuid4().hex[:20].upper()}"
        )

        return Response({
            "success": True,
            "message": "Payment record created. Payment is pending verification.",
            "data": PaymentSerializer(payment).data
        }, status=status.HTTP_201_CREATED)


# 2. MY PAYMENTS - CUSTOMER
class MyPaymentsAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        if request.user.role != "CUSTOMER":
            return Response({
                "success": False,
                "message": "Only Customer can view own payments."
            }, status=status.HTTP_403_FORBIDDEN)

        queryset = Payment.objects.filter(
            customer=request.user,
            is_active=True
        ).select_related("care_request", "subscription")

        return Response({
            "success": True,
            "message": "My payments fetched successfully.",
            "data": PaymentSerializer(queryset, many=True).data
        }, status=status.HTTP_200_OK)


# 3. ALL PAYMENTS - ADMIN
class AllPaymentsAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can view all payments."
            }, status=status.HTTP_403_FORBIDDEN)

        queryset = own_payments(request.user, Payment.objects.filter(
            is_active=True
        )).select_related(
            "customer", "care_request", "care_request__patient",
            "care_request__service", "subscription", "subscription__plan",
            "equipment_request", "paid_to", "verified_by", "commission",
            "invoice",
        ).prefetch_related(
            "care_request__assignments__caretaker",
        )
        queryset, total = paginate(request, queryset)

        return Response({
            "success": True,
            "message": "All payments fetched successfully.",
            "count": total,
            "data": PaymentSerializer(queryset, many=True).data
        }, status=status.HTTP_200_OK)


# 4. PAYMENT DETAIL - ADMIN / OWNER CUSTOMER
class PaymentDetailAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        payment_id = read_id(request.data, "payment_id")

        if not payment_id:
            return Response({
                "success": False,
                "message": "payment_id is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        queryset = Payment.objects.filter(is_active=True)

        if request.user.role == "CUSTOMER":
            queryset = queryset.filter(customer=request.user)

        elif not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Permission denied."
            }, status=status.HTTP_403_FORBIDDEN)

        payment = get_object_or_404(
            own_payments(request.user, queryset), id=payment_id)

        return Response({
            "success": True,
            "message": "Payment detail fetched successfully.",
            "data": PaymentSerializer(payment).data
        }, status=status.HTTP_200_OK)


# 5. VERIFY PAYMENT - ADMIN MANUAL VERIFICATION
class VerifyPaymentAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can verify payment."
            }, status=status.HTTP_403_FORBIDDEN)

        payment_id = read_id(request.data, "payment_id")
        payment_status = request.data.get("status")
        reference = read_text(request.data, "verification_reference",
                              required=False, max_length=150)

        if not payment_id or not payment_status:
            return Response({
                "success": False,
                "message": "payment_id and status are required."
            }, status=status.HTTP_400_BAD_REQUEST)

        if payment_status not in ["SUCCESS", "FAILED"]:
            return Response({
                "success": False,
                "message": "Status must be SUCCESS or FAILED."
            }, status=status.HTTP_400_BAD_REQUEST)

        try:
            with transaction.atomic():
                payment = get_object_or_404(
                    Payment.objects.select_for_update(),
                    id=payment_id,
                    is_active=True,
                )
                if payment_status == "SUCCESS" and not reference:
                    reference = payment.utr_number or None
                if payment_status == "SUCCESS" and not reference:
                    return Response({
                        "success": False,
                        "message": "verification_reference is required for manual success verification."
                    }, status=status.HTTP_400_BAD_REQUEST)

                # A caretaker admin confirms only money paid to them.
                if request.user.role == "CARETAKER_ADMIN" and (
                    (payment.paid_to_id and payment.paid_to_id != request.user.id)
                    or not own_payments(
                        request.user, Payment.objects.filter(id=payment.id)).exists()
                ):
                    return Response({
                        "success": False,
                        "message": "This payment was made to another admin."
                        if payment.paid_to_id else
                        "Only the super admin can confirm this payment."
                    }, status=status.HTTP_403_FORBIDDEN)

                if payment.status != "PENDING":
                    return Response({
                        "success": False,
                        "message": "Only pending payments can be verified."
                    }, status=status.HTTP_400_BAD_REQUEST)

                payment.status = payment_status
                payment.verification_reference = reference
                payment.verified_by = request.user
                payment.verified_at = timezone.now()
                payment.save()
                from apps.audit_logs.helpers import log_action
                action = "APPROVE" if payment_status == "SUCCESS" else "REJECT"
                log_action(request, action, "PAYMENTS", payment,
                           f"Payment changed to {payment_status}.")

                if payment_status == "SUCCESS" and payment.subscription:
                    subscription = payment.subscription
                    subscription.status = "ACTIVE"
                    subscription.save(update_fields=["status", "updated_at"])
        except IntegrityError:
            return Response({
                "success": False,
                "message": "This payment could not be saved because it conflicts with another record."
            }, status=status.HTTP_400_BAD_REQUEST)

        return Response({
            "success": True,
            "message": "Payment status manually verified.",
            "data": PaymentSerializer(payment).data
        }, status=status.HTTP_200_OK)


# 6. REFUND PAYMENT - ADMIN
class RefundPaymentAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can manage refunds."
            }, status=status.HTTP_403_FORBIDDEN)

        payment_id = read_id(request.data, "payment_id")
        refund_reason = read_text(request.data, "refund_reason")

        if not payment_id:
            return Response({
                "success": False,
                "message": "payment_id is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        if not refund_reason:
            return Response({
                "success": False,
                "message": "refund_reason is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        with transaction.atomic():
            payment = get_object_or_404(
                own_payments(request.user, Payment.objects.select_for_update()),
                id=payment_id,
                is_active=True
            )
            if payment.status != "SUCCESS":
                return Response({
                    "success": False,
                    "message": "Only successful payments can be refunded."
                }, status=status.HTTP_400_BAD_REQUEST)
            payment.status = "REFUND_PENDING"
            payment.refund_reason = refund_reason
            payment.save(update_fields=[
                "status", "refund_reason", "updated_at"
            ])

        return Response({
            "success": True,
            "message": "Refund request recorded. Actual refund must be processed through the payment gateway.",
            "data": PaymentSerializer(payment).data
        }, status=status.HTTP_200_OK)


class RefundCompleteAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can manage refunds."
            }, status=status.HTTP_403_FORBIDDEN)

        payment_id = read_id(request.data, "payment_id")
        refund_reference = request.data.get("refund_reference")
        if not payment_id or not refund_reference:
            return Response({
                "success": False,
                "message": "payment_id and refund_reference are required."
            }, status=status.HTTP_400_BAD_REQUEST)

        with transaction.atomic():
            payment = get_object_or_404(
                own_payments(request.user, Payment.objects.select_for_update()),
                id=payment_id,
                is_active=True,
            )
            if payment.status != "REFUND_PENDING":
                return Response({
                    "success": False,
                    "message": "Only refund pending payments can be completed."
                }, status=status.HTTP_400_BAD_REQUEST)

            payment.status = "REFUNDED"
            payment.refund_reference = refund_reference
            payment.save(update_fields=[
                "status", "refund_reference", "updated_at"])
            from apps.audit_logs.helpers import log_action
            log_action(request, "UPDATE", "PAYMENTS", payment,
                       "Refund completed.")

            from apps.invoices.models import Invoice
            Invoice.objects.select_for_update().filter(
                payment=payment).update(status="CANCELLED", updated_at=timezone.now())

            from .models import Commission
            commission = Commission.objects.select_for_update().filter(
                payment=payment).first()
            commission_paid = bool(commission and commission.status == "PAID")
            if commission and commission.status == "DUE":
                commission.status = "WAIVED"
                commission.save(update_fields=["status", "updated_at"])

        message = "Refund completed."
        if commission_paid:
            message += " The commission was already paid and was not changed."
        return Response({
            "success": True,
            "message": message,
            "data": PaymentSerializer(payment).data,
        }, status=status.HTTP_200_OK)


# 7. UPDATE PAYMENT NOTES - ADMIN
class UpdatePaymentAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can update payment notes."
            }, status=status.HTTP_403_FORBIDDEN)

        payment_id = read_id(request.data, "payment_id")

        if not payment_id:
            return Response({
                "success": False,
                "message": "payment_id is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        payment = get_object_or_404(
            own_payments(request.user, Payment.objects.all()),
            id=payment_id,
            is_active=True
        )

        notes = read_text(request.data, "notes")

        if notes is None:
            return Response({
                "success": False,
                "message": "notes is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        payment.notes = notes
        payment.save(update_fields=["notes", "updated_at"])

        return Response({
            "success": True,
            "message": "Payment notes updated successfully.",
            "data": PaymentSerializer(payment).data
        }, status=status.HTTP_200_OK)


# 8. DELETE PAYMENT - ADMIN (SOFT DELETE)
class DeletePaymentAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can deactivate payment."
            }, status=status.HTTP_403_FORBIDDEN)

        payment_id = read_id(request.data, "payment_id")

        if not payment_id:
            return Response({
                "success": False,
                "message": "payment_id is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        with transaction.atomic():
            payment = get_object_or_404(
                own_payments(request.user, Payment.objects.select_for_update()),
                id=payment_id,
                is_active=True
            )
            if payment.status in ("SUCCESS", "REFUND_PENDING", "REFUNDED"):
                return Response({
                    "success": False,
                    "message": "This payment cannot be deleted in its current status."
                }, status=status.HTTP_400_BAD_REQUEST)
            payment.is_active = False
            payment.save(update_fields=["is_active", "updated_at"])

        return Response({
            "success": True,
            "message": "Payment record deactivated successfully."
        }, status=status.HTTP_200_OK)


# 9. FILTER PAYMENTS BY STATUS - ADMIN
class FilterPaymentsByStatusAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can filter payments."
            }, status=status.HTTP_403_FORBIDDEN)

        payment_status = request.data.get("status")

        valid_statuses = [
            choice[0] for choice in Payment.STATUS_CHOICES
        ]

        if payment_status not in valid_statuses:
            return Response({
                "success": False,
                "message": "Invalid or missing status.",
                "valid_statuses": valid_statuses
            }, status=status.HTTP_400_BAD_REQUEST)

        queryset = own_payments(request.user, Payment.objects.filter(
            status=payment_status,
            is_active=True
        ))

        return Response({
            "success": True,
            "message": "Payments filtered successfully.",
            "data": PaymentSerializer(queryset, many=True).data
        }, status=status.HTTP_200_OK)


# 10. FILTER PAYMENTS BY DATE - ADMIN
class FilterPaymentsByDateAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can filter payments."
            }, status=status.HTTP_403_FORBIDDEN)

        payment_date = read_date(request.data, "payment_date")

        if not payment_date:
            return Response({
                "success": False,
                "message": "payment_date is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        start, end = kolkata_day_bounds(payment_date)
        queryset = own_payments(request.user, Payment.objects.filter(
            created_at__gte=start,
            created_at__lt=end,
            is_active=True
        ))

        return Response({
            "success": True,
            "message": "Payments filtered by date.",
            "data": PaymentSerializer(queryset, many=True).data
        }, status=status.HTTP_200_OK)
