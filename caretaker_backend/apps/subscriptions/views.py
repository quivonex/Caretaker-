from django.db import transaction
from django.db.models import Q
from django.shortcuts import get_object_or_404
from django.utils import timezone

from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework.permissions import IsAuthenticated
from rest_framework import status
from django.utils import timezone
from datetime import timedelta
from .models import SubscriptionPlan, CustomerSubscription
from apps.common.params import read_bool, read_id
from apps.common.conflicts import check_last_updated
from .serializers import (
    SubscriptionPlanSerializer,
    CustomerSubscriptionSerializer,
)


def is_admin(user):
    return user.role in ["SUPER_ADMIN", "CARETAKER_ADMIN"]


# 1. CREATE SUBSCRIPTION PLAN - ADMIN
class CreateSubscriptionPlanAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if request.user.role != "SUPER_ADMIN":
            return Response({
                "success": False,
                "message": "Only Admin can create subscription plans."
            }, status=status.HTTP_403_FORBIDDEN)

        serializer = SubscriptionPlanSerializer(data=request.data)

        if serializer.is_valid():
            plan = serializer.save()
            from apps.audit_logs.helpers import log_action
            log_action(request, "CREATE", "SUBSCRIPTIONS", plan,
                       "Subscription plan created.")

            return Response({
                "success": True,
                "message": "Subscription plan created successfully.",
                "data": serializer.data
            }, status=status.HTTP_201_CREATED)

        return Response({
            "success": False,
            "errors": serializer.errors
        }, status=status.HTTP_400_BAD_REQUEST)


# 2. LIST ACTIVE SUBSCRIPTION PLANS - AUTHENTICATED USERS
class SubscriptionPlanListAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        queryset = SubscriptionPlan.objects.filter(is_active=True)

        return Response({
            "success": True,
            "message": "Subscription plans fetched successfully.",
            "data": SubscriptionPlanSerializer(queryset, many=True).data
        }, status=status.HTTP_200_OK)


# 3. UPDATE SUBSCRIPTION PLAN - ADMIN
class UpdateSubscriptionPlanAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if request.user.role != "SUPER_ADMIN":
            return Response({
                "success": False,
                "message": "Only Admin can update subscription plans."
            }, status=status.HTTP_403_FORBIDDEN)

        plan_id = read_id(request.data, "plan_id")

        if not plan_id:
            return Response({
                "success": False,
                "message": "plan_id is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        plan = get_object_or_404(SubscriptionPlan, id=plan_id)

        if not check_last_updated(request, plan):
            return Response({
                "success": False,
                "message": "Someone else changed this record. Please open it again."
            }, status=status.HTTP_409_CONFLICT)

        serializer = SubscriptionPlanSerializer(
            plan,
            data=request.data,
            partial=True
        )

        if serializer.is_valid():
            plan = serializer.save()
            from apps.audit_logs.helpers import log_action
            log_action(request, "UPDATE", "SUBSCRIPTIONS", plan,
                       "Subscription plan updated.")

            return Response({
                "success": True,
                "message": "Subscription plan updated successfully.",
                "data": serializer.data
            }, status=status.HTTP_200_OK)

        return Response({
            "success": False,
            "errors": serializer.errors
        }, status=status.HTTP_400_BAD_REQUEST)


# 4. DELETE SUBSCRIPTION PLAN - ADMIN (SOFT DELETE)
class DeleteSubscriptionPlanAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if request.user.role != "SUPER_ADMIN":
            return Response({
                "success": False,
                "message": "Only Admin can deactivate subscription plans."
            }, status=status.HTTP_403_FORBIDDEN)

        plan_id = read_id(request.data, "plan_id")

        if not plan_id:
            return Response({
                "success": False,
                "message": "plan_id is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        plan = get_object_or_404(SubscriptionPlan, id=plan_id)
        plan.is_active = False
        plan.save(update_fields=["is_active", "updated_at"])
        from apps.audit_logs.helpers import log_action
        log_action(request, "DELETE", "SUBSCRIPTIONS", plan,
                   "Subscription plan deactivated.")

        return Response({
            "success": True,
            "message": "Subscription plan deactivated successfully."
        }, status=status.HTTP_200_OK)


# 5. SUBSCRIBE TO PLAN - CUSTOMER
class CreateCustomerSubscriptionAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if request.user.role != "CUSTOMER":
            return Response({
                "success": False,
                "message": "Only Customer can subscribe to a plan."
            }, status=status.HTTP_403_FORBIDDEN)

        plan_id = read_id(request.data, "plan")

        if not plan_id:
            return Response({
                "success": False,
                "message": "plan is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        plan = get_object_or_404(
            SubscriptionPlan,
            id=plan_id,
            is_active=True
        )

        with transaction.atomic():
            from apps.accounts.models import User
            User.objects.select_for_update().get(id=request.user.id)
            current = CustomerSubscription.objects.filter(
                customer=request.user,
                end_date__gte=timezone.localdate()
            )

            if current.filter(status="ACTIVE").exists():
                return Response({
                    "success": False,
                    "message": "You already have an active subscription."
                }, status=status.HTTP_400_BAD_REQUEST)

            # "Buy now" again on the same plan: reuse the unpaid one.
            pending_same = current.filter(status="PENDING", plan=plan).first()
            if pending_same:
                return Response({
                    "success": True,
                    "message": "Complete the payment to activate this plan.",
                    "data": CustomerSubscriptionSerializer(pending_same).data
                }, status=status.HTTP_200_OK)

            # Switching to another plan before paying: drop the old unpaid one.
            current.filter(status="PENDING").exclude(
                payments__status="SUCCESS"
            ).update(status="CANCELLED")

            start_date = timezone.localdate()

            subscription = CustomerSubscription.objects.create(
                customer=request.user,
                plan=plan,
                start_date=start_date,
                end_date=start_date + timedelta(days=plan.duration_days - 1),
                status="PENDING",
                auto_renew=read_bool(request.data, "auto_renew", required=False) or False,
                notes=request.data.get("notes")
            )

        return Response({
            "success": True,
            "message": "Subscription request created. Complete payment to activate it.",
            "data": CustomerSubscriptionSerializer(subscription).data
        }, status=status.HTTP_201_CREATED)


# 6. MY SUBSCRIPTIONS - CUSTOMER
class MySubscriptionsAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if request.user.role != "CUSTOMER":
            return Response({
                "success": False,
                "message": "Only Customer can view own subscriptions."
            }, status=status.HTTP_403_FORBIDDEN)

        queryset = CustomerSubscription.objects.filter(
            customer=request.user
        ).select_related("plan")

        return Response({
            "success": True,
            "message": "Your subscriptions fetched successfully.",
            "data": CustomerSubscriptionSerializer(
                queryset, many=True
            ).data
        }, status=status.HTTP_200_OK)


# 7. ALL SUBSCRIPTIONS - ADMIN
class AllSubscriptionsAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can view all subscriptions."
            }, status=status.HTTP_403_FORBIDDEN)

        queryset = CustomerSubscription.objects.select_related(
            "customer", "plan"
        ).all()

        return Response({
            "success": True,
            "message": "All subscriptions fetched successfully.",
            "data": CustomerSubscriptionSerializer(
                queryset, many=True
            ).data
        }, status=status.HTTP_200_OK)


# 8. SUBSCRIPTION DETAIL - ADMIN / OWNER CUSTOMER
class SubscriptionDetailAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        subscription_id = read_id(request.data, "subscription_id")

        if not subscription_id:
            return Response({
                "success": False,
                "message": "subscription_id is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        queryset = CustomerSubscription.objects.select_related(
            "customer", "plan"
        )

        if request.user.role == "CUSTOMER":
            queryset = queryset.filter(customer=request.user)
        elif request.user.role != "SUPER_ADMIN":
            return Response({
                "success": False,
                "message": "Permission denied."
            }, status=status.HTTP_403_FORBIDDEN)

        subscription = get_object_or_404(
            queryset,
            id=subscription_id
        )

        return Response({
            "success": True,
            "message": "Subscription detail fetched successfully.",
            "data": CustomerSubscriptionSerializer(subscription).data
        }, status=status.HTTP_200_OK)


# 9. CANCEL SUBSCRIPTION - OWNER CUSTOMER / ADMIN
class CancelSubscriptionAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        subscription_id = read_id(request.data, "subscription_id")

        if not subscription_id:
            return Response({
                "success": False,
                "message": "subscription_id is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        queryset = CustomerSubscription.objects.all()

        if request.user.role == "CUSTOMER":
            queryset = queryset.filter(customer=request.user)
        elif not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Permission denied."
            }, status=status.HTTP_403_FORBIDDEN)

        subscription = get_object_or_404(
            queryset,
            id=subscription_id
        )

        if subscription.effective_status in ["CANCELLED", "EXPIRED"]:
            return Response({
                "success": False,
                "message": "This subscription cannot be cancelled."
            }, status=status.HTTP_400_BAD_REQUEST)

        subscription.status = "CANCELLED"
        subscription.auto_renew = False
        subscription.save(update_fields=[
            "status", "auto_renew", "updated_at"
        ])

        return Response({
            "success": True,
            "message": "Subscription cancelled successfully.",
            "data": CustomerSubscriptionSerializer(subscription).data
        }, status=status.HTTP_200_OK)


# 10. FILTER SUBSCRIPTIONS BY STATUS - ADMIN
class FilterSubscriptionsByStatusAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can filter subscriptions."
            }, status=status.HTTP_403_FORBIDDEN)

        subscription_status = request.data.get("status")

        if not subscription_status:
            return Response({
                "success": False,
                "message": "status is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        valid_statuses = [
            choice[0] for choice in CustomerSubscription.STATUS_CHOICES
        ]

        if subscription_status not in valid_statuses:
            return Response({
                "success": False,
                "message": "Invalid status.",
                "valid_statuses": valid_statuses
            }, status=status.HTTP_400_BAD_REQUEST)

        queryset = CustomerSubscription.objects.all()
        if subscription_status == "EXPIRED":
            queryset = queryset.filter(
                Q(status="EXPIRED")
                | Q(status="ACTIVE", end_date__lt=timezone.localdate())
            )
        else:
            queryset = queryset.filter(status=subscription_status)
        queryset = queryset.select_related("customer", "plan")

        return Response({
            "success": True,
            "message": "Subscriptions filtered successfully.",
            "data": CustomerSubscriptionSerializer(
                queryset, many=True
            ).data
        }, status=status.HTTP_200_OK)
