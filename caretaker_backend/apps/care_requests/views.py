
from django.db import transaction
from django.db.models import Prefetch, Q
from django.shortcuts import get_object_or_404
from django.utils import timezone

from rest_framework.views import APIView
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework import status

from .models import CareRequest
from .serializers import CareRequestSerializer


from apps.common.dates import kolkata_date_range
from apps.common.params import read_date, read_id
from apps.common.pagination import paginate
ADMIN_ROLES = ["SUPER_ADMIN", "CARETAKER_ADMIN"]


class CareRequestBaseAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def is_admin(self, request):
        return request.user.role in ADMIN_ROLES

    def denied(self):
        return Response({
            "success": False,
            "message": "You do not have permission to perform this action."
        }, status=status.HTTP_403_FORBIDDEN)

    def not_found(self):
        return Response({
            "success": False,
            "message": "Care request not found."
        }, status=status.HTTP_404_NOT_FOUND)


class CreateCareRequestAPIView(CareRequestBaseAPIView):
    # Customer Mobile App
    def post(self, request):
        if request.user.role != "CUSTOMER":
            return self.denied()

        with transaction.atomic():
            from apps.accounts.models import User
            User.objects.select_for_update().get(id=request.user.id)
            serializer = CareRequestSerializer(
                data=request.data,
                context={"request": request}
            )
            if not serializer.is_valid():
                return Response({
                    "success": False,
                    "errors": serializer.errors
                }, status=status.HTTP_400_BAD_REQUEST)
            patient = serializer.validated_data["patient"]
            service = serializer.validated_data["service"]
            date = serializer.validated_data["preferred_date"]
            time = serializer.validated_data.get("preferred_time")
            duplicate = CareRequest.objects.filter(
                customer=request.user,
                patient=patient,
                service=service,
                preferred_date=date,
                preferred_time=time,
                status__in=["PENDING", "REVIEWING", "APPROVED",
                            "ASSIGNED", "IN_PROGRESS"],
            ).exists()
            if duplicate:
                return Response({
                    "success": False,
                    "message": "You already have an open request for this booking."
                }, status=status.HTTP_409_CONFLICT)
            extra = {}
            center = serializer.validated_data.get("care_center")
            if center is not None:
                extra["handled_by"] = center.owner
            care_request = serializer.save(customer=request.user, **extra)

            return Response({
                "success": True,
                "message": "Care request created successfully.",
                "data": CareRequestSerializer(
                    care_request, context={"request": request}).data
            }, status=status.HTTP_201_CREATED)

class MyCareRequestsAPIView(CareRequestBaseAPIView):
    # Customer Mobile App
    def post(self, request):
        if request.user.role != "CUSTOMER":
            return self.denied()

        queryset = CareRequest.objects.filter(
            customer=request.user
        ).select_related("patient", "service", "address", "customer")

        return Response({
            "success": True,
            "count": queryset.count(),
            "data": CareRequestSerializer(queryset, many=True, context={"request": request}).data
        })


class CareRequestDetailAPIView(CareRequestBaseAPIView):
    # Customer App / Admin Panel / Super Admin Panel
    def post(self, request):
        if request.user.role == "CUSTOMER":
            queryset = CareRequest.objects.filter(customer=request.user)
        elif self.is_admin(request):
            queryset = CareRequest.objects.all()
        else:
            return self.denied()

        obj = queryset.filter(
            id=read_id(request.data, "request_id")
        ).select_related("patient", "service", "address", "customer").first()

        if not obj:
            return self.not_found()

        return Response({
            "success": True,
            "data": CareRequestSerializer(obj, context={"request": request}).data
        })


class AllCareRequestsAPIView(CareRequestBaseAPIView):
    # Caretaker Admin Panel / Super Admin Panel
    def post(self, request):
        if not self.is_admin(request):
            return self.denied()

        from apps.assignments.models import Assignment
        from apps.ratings.models import Rating
        queryset = CareRequest.objects.all().select_related(
            "patient", "service", "address", "customer", "handled_by",
            "care_center",
        ).prefetch_related(
            Prefetch(
                "assignments",
                queryset=Assignment.objects.filter(is_active=True).select_related(
                    "caretaker", "caretaker__caretaker_profile"),
                to_attr="_active_assignments",
            ),
            Prefetch(
                "assignments__caretaker__received_ratings",
                queryset=Rating.objects.filter(is_active=True),
                to_attr="_active_ratings",
            ),
        )
        queryset, total = paginate(request, queryset)

        return Response({
            "success": True,
            "count": total,
            "data": CareRequestSerializer(
                queryset, many=True, context={"request": request}
            ).data
        })


class UpdateCareRequestAPIView(CareRequestBaseAPIView):
    # Customer Mobile App - own Pending request only
    def post(self, request):
        if request.user.role != "CUSTOMER":
            return self.denied()

        obj = CareRequest.objects.filter(
            id=read_id(request.data, "request_id"),
            customer=request.user
        ).first()

        if not obj:
            return self.not_found()

        if obj.status != "PENDING":
            return Response({
                "success": False,
                "message": "Only Pending requests can be updated."
            }, status=status.HTTP_400_BAD_REQUEST)

        data = request.data.copy()
        data.pop("request_id", None)

        serializer = CareRequestSerializer(
            obj,
            data=data,
            partial=True,
            context={"request": request}
        )

        if serializer.is_valid():
            center = serializer.validated_data.get(
                "care_center", obj.care_center if obj.care_location == "CENTER" else None)
            if "care_center" in serializer.validated_data or "care_location" in serializer.validated_data:
                # Center booking -> that center's admin; home care -> any admin.
                serializer.save(handled_by=center.owner if center else None)
            else:
                serializer.save()
            return Response({
                "success": True,
                "message": "Care request updated successfully.",
                "data": serializer.data
            })

        return Response({
            "success": False,
            "errors": serializer.errors
        }, status=status.HTTP_400_BAD_REQUEST)


class CancelCareRequestAPIView(CareRequestBaseAPIView):
    # Customer Mobile App - own Pending request only
    def post(self, request):
        if request.user.role != "CUSTOMER":
            return self.denied()

        obj = CareRequest.objects.filter(
            id=read_id(request.data, "request_id"),
            customer=request.user
        ).first()

        if not obj:
            return self.not_found()

        if obj.status not in ["PENDING", "REVIEWING"]:
            return Response({
                "success": False,
                "message": "This request cannot be cancelled."
            }, status=status.HTTP_400_BAD_REQUEST)

        obj.status = "CANCELLED"
        obj.save()

        return Response({
            "success": True,
            "message": "Care request cancelled successfully."
        })


class UpdateCareRequestStatusAPIView(CareRequestBaseAPIView):
    # Caretaker Admin Panel / Super Admin Panel
    def post(self, request):
        if not self.is_admin(request):
            return self.denied()

        obj = CareRequest.objects.filter(
            id=read_id(request.data, "request_id")
        ).first()

        if not obj:
            return self.not_found()

        if (
            request.user.role == "CARETAKER_ADMIN"
            and obj.handled_by_id
            and obj.handled_by_id != request.user.id
        ):
            return Response({
                "success": False,
                "message": "This request was accepted by another caretaker admin."
            }, status=status.HTTP_403_FORBIDDEN)

        new_status = request.data.get("status")

        valid_statuses = [
            choice[0] for choice in CareRequest.STATUS_CHOICES
        ]

        if new_status not in valid_statuses:
            return Response({
                "success": False,
                "message": "Invalid care request status.",
                "allowed_statuses": valid_statuses
            }, status=status.HTTP_400_BAD_REQUEST)

        allowed = {
            "PENDING": {"REVIEWING", "APPROVED", "REJECTED", "CANCELLED"},
            "REVIEWING": {"APPROVED", "REJECTED", "CANCELLED"},
            "APPROVED": {"REJECTED", "CANCELLED"},
            "ASSIGNED": {"CANCELLED"},
            "IN_PROGRESS": {"CANCELLED"},
        }
        if new_status != obj.status and new_status not in allowed.get(obj.status, set()):
            return Response({
                "success": False,
                "message": "This status change is not allowed."
            }, status=status.HTTP_400_BAD_REQUEST)

        with transaction.atomic():
            obj = CareRequest.objects.select_for_update().get(pk=obj.pk)
            obj.status = new_status
            if "admin_notes" in request.data:
                obj.admin_notes = request.data.get("admin_notes", "")
            if "rejection_reason" in request.data:
                obj.rejection_reason = request.data.get("rejection_reason", "")
            obj.save()
            from apps.audit_logs.helpers import log_action
            action = {
                "APPROVED": "APPROVE",
                "REJECTED": "REJECT",
                "CANCELLED": "CANCEL",
            }.get(new_status, "UPDATE")
            log_action(request, action, "CARE_REQUESTS", obj,
                       f"Care request changed to {new_status}.")

            if new_status in ("CANCELLED", "REJECTED"):
                from apps.assignments.models import Assignment
                assignments = Assignment.objects.filter(
                    care_request=obj, is_active=True,
                    status__in=["ASSIGNED", "ACCEPTED"])
                ids = list(assignments.values_list("caretaker_id", flat=True))
                assignments.update(status="CANCELLED", updated_at=timezone.now())
                if ids:
                    from apps.notifications.signals import notify
                    notify(ids, "Job cancelled",
                           f"{obj.patient.patient_name}'s booking was cancelled.",
                           "ASSIGNMENT", obj.id)

        return Response({
            "success": True,
            "message": "Care request status updated successfully.",
            "data": CareRequestSerializer(obj, context={"request": request}).data
        })


class FilterCareRequestsByStatusAPIView(CareRequestBaseAPIView):
    # Caretaker Admin Panel / Super Admin Panel
    def post(self, request):
        if not self.is_admin(request):
            return self.denied()

        request_status = request.data.get("status")

        valid_statuses = [
            choice[0] for choice in CareRequest.STATUS_CHOICES
        ]

        if request_status not in valid_statuses:
            return Response({
                "success": False,
                "message": "Invalid status.",
                "allowed_statuses": valid_statuses
            }, status=status.HTTP_400_BAD_REQUEST)

        queryset = CareRequest.objects.filter(
            status=request_status
        ).select_related("patient", "service", "address", "customer")

        return Response({
            "success": True,
            "count": queryset.count(),
            "data": CareRequestSerializer(queryset, many=True, context={"request": request}).data
        })


class FilterCareRequestsByDateAPIView(CareRequestBaseAPIView):
    # Caretaker Admin Panel / Super Admin Panel
    def post(self, request):
        if not self.is_admin(request):
            return self.denied()

        start_date = read_date(request.data, "start_date")
        end_date = read_date(request.data, "end_date")

        if not start_date or not end_date:
            return Response({
                "success": False,
                "message": "Both start_date and end_date are required."
            }, status=status.HTTP_400_BAD_REQUEST)

        if start_date > end_date:
            return Response({
                "success": False,
                "message": "start_date cannot be after end_date."
            }, status=status.HTTP_400_BAD_REQUEST)

        range_start, range_end = kolkata_date_range(start_date, end_date)
        queryset = CareRequest.objects.filter(
            created_at__gte=range_start,
            created_at__lt=range_end,
        ).select_related("patient", "service", "address", "customer")

        return Response({
            "success": True,
            "count": queryset.count(),
            "data": CareRequestSerializer(queryset, many=True, context={"request": request}).data
        })


class SearchCareRequestsAPIView(CareRequestBaseAPIView):
    # Caretaker Admin Panel / Super Admin Panel
    def post(self, request):
        if not self.is_admin(request):
            return self.denied()

        search = request.data.get("search", "").strip()

        if not search:
            return Response({
                "success": False,
                "message": "Search value is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        queryset = CareRequest.objects.filter(
            Q(customer__email__icontains=search)
            | Q(customer__first_name__icontains=search)
            | Q(customer__last_name__icontains=search)
            | Q(patient__patient_name__icontains=search)
            | Q(service__name__icontains=search)
            | Q(address__phone__icontains=search)
        ).select_related("patient", "service", "address", "customer")

        return Response({
            "success": True,
            "count": queryset.count(),
            "data": CareRequestSerializer(queryset, many=True, context={"request": request}).data
        })



# ---------- Caretaker admin: accept / reject a customer request ----------
from django.db import transaction  # noqa: E402
from django.utils import timezone  # noqa: E402


class AdminAcceptCareRequestAPIView(CareRequestBaseAPIView):
    """First caretaker admin to accept gets the request (status APPROVED).
    Everyone else then sees it as accepted, without buttons."""

    def post(self, request):
        if not self.is_admin(request):
            return self.denied()
        with transaction.atomic():
            obj = CareRequest.objects.select_for_update().filter(
                id=read_id(request.data, "request_id")).first()
            if not obj:
                return self.not_found()
            if obj.handled_by_id and obj.handled_by_id != request.user.id:
                return Response({
                    "success": False,
                    "message": "Another caretaker admin has already accepted this request.",
                    "data": CareRequestSerializer(obj, context={"request": request}).data,
                }, status=status.HTTP_409_CONFLICT)
            if obj.status not in ["PENDING", "REVIEWING"]:
                return Response({
                    "success": False,
                    "message": f"Only new requests can be accepted (now {obj.get_status_display()})."
                }, status=status.HTTP_400_BAD_REQUEST)
            if not obj.customer.is_active:
                return Response({
                    "success": False,
                    "message": "This customer account is not active."
                }, status=status.HTTP_400_BAD_REQUEST)
            obj.handled_by = request.user
            obj.handled_at = timezone.now()
            obj.status = "APPROVED"
            if request.data.get("admin_notes"):
                obj.admin_notes = request.data.get("admin_notes")
            obj.save()
            from apps.audit_logs.helpers import log_action
            log_action(request, "APPROVE", "CARE_REQUESTS", obj,
                       "Care request accepted.")
        return Response({
            "success": True,
            "message": "Request accepted. Now assign a caretaker from your team.",
            "data": CareRequestSerializer(obj, context={"request": request}).data,
        })


class AdminRejectCareRequestAPIView(CareRequestBaseAPIView):
    def post(self, request):
        if not self.is_admin(request):
            return self.denied()
        reason = (request.data.get("rejection_reason") or "").strip()
        if not reason:
            return Response({"success": False, "message": "rejection_reason is required."},
                            status=status.HTTP_400_BAD_REQUEST)
        with transaction.atomic():
            obj = CareRequest.objects.select_for_update().filter(
                id=read_id(request.data, "request_id")).first()
            if not obj:
                return self.not_found()
            if obj.handled_by_id and obj.handled_by_id != request.user.id:
                return Response({
                    "success": False,
                    "message": "Another caretaker admin has already accepted this request."
                }, status=status.HTTP_409_CONFLICT)
            if obj.status not in ["PENDING", "REVIEWING", "APPROVED"]:
                return Response({
                    "success": False,
                    "message": "This request can no longer be rejected."
                }, status=status.HTTP_400_BAD_REQUEST)
            obj.status = "REJECTED"
            obj.rejection_reason = reason
            obj.handled_by = request.user
            obj.handled_at = timezone.now()
            obj.save()
            from apps.audit_logs.helpers import log_action
            log_action(request, "REJECT", "CARE_REQUESTS", obj,
                       "Care request rejected.")
        return Response({
            "success": True,
            "message": "Request rejected.",
            "data": CareRequestSerializer(obj, context={"request": request}).data,
        })


class ChangeCareRequestAdminAPIView(CareRequestBaseAPIView):
    """Super admin moves an open request from an inactive admin."""

    def post(self, request):
        if request.user.role != "SUPER_ADMIN":
            return self.denied()
        request_id = read_id(request.data, "request_id")
        admin_id = read_id(request.data, "admin_id")
        if not request_id or not admin_id:
            return Response({
                "success": False,
                "message": "request_id and admin_id are required."
            }, status=status.HTTP_400_BAD_REQUEST)

        with transaction.atomic():
            from apps.accounts.models import User
            obj = get_object_or_404(
                CareRequest.objects.select_for_update().select_related("handled_by"),
                id=request_id)
            target = get_object_or_404(
                User.objects.select_for_update(),
                id=admin_id,
                role="CARETAKER_ADMIN",
                is_active=True,
            )
            if obj.status not in ("PENDING", "REVIEWING", "APPROVED",
                                  "ASSIGNED", "IN_PROGRESS"):
                return Response({
                    "success": False,
                    "message": "Only open care requests can be moved."
                }, status=status.HTTP_400_BAD_REQUEST)
            if not obj.handled_by_id or obj.handled_by.is_active:
                return Response({
                    "success": False,
                    "message": "This request is not handled by an inactive admin."
                }, status=status.HTTP_400_BAD_REQUEST)
            obj.handled_by = target
            obj.save(update_fields=["handled_by", "updated_at"])

        return Response({
            "success": True,
            "message": "Care request moved to the active admin.",
            "data": CareRequestSerializer(obj, context={"request": request}).data,
        })


# ---------- Customer: accept / reject the caretaker who was assigned ----------
class CustomerResponseAPIView(CareRequestBaseAPIView):
    """POST {request_id, caretaker_id (or assignment_id), decision ACCEPT|REJECT, reason}.

    ACCEPT: the customer is fine with this caretaker.
    REJECT: the assignment is closed (status CUSTOMER_REJECTED) and the
    request goes back to the caretaker admin (APPROVED) to send another
    caretaker. Allowed until the caretaker has reached the patient."""

    def post(self, request):
        from apps.assignments.models import Assignment
        from apps.assignments.serializers import AssignmentSerializer

        if request.user.role != "CUSTOMER":
            return self.denied()
        decision = str(request.data.get("decision") or "").upper()
        if decision not in ("ACCEPT", "REJECT"):
            return Response({"success": False, "message": "decision must be ACCEPT or REJECT."},
                            status=status.HTTP_400_BAD_REQUEST)
        reason = (request.data.get("reason") or "").strip()
        if decision == "REJECT" and not reason:
            return Response({"success": False, "message": "Please give a reason."},
                            status=status.HTTP_400_BAD_REQUEST)

        with transaction.atomic():
            care_request = CareRequest.objects.select_for_update().filter(
                id=read_id(request.data, "request_id"), customer=request.user).first()
            if not care_request:
                return self.not_found()
            assignments = Assignment.objects.select_for_update().filter(
                care_request=care_request, is_active=True,
                status__in=["ASSIGNED", "ACCEPTED"])
            if read_id(request.data, "assignment_id", required=False):
                assignments = assignments.filter(id=read_id(request.data, "assignment_id"))
            elif read_id(request.data, "caretaker_id", required=False):
                assignments = assignments.filter(caretaker_id=read_id(request.data, "caretaker_id"))
            assignment = assignments.order_by("-assigned_at").first()
            if not assignment:
                return Response({"success": False,
                                 "message": "No caretaker is waiting for your answer on this request."},
                                status=status.HTTP_404_NOT_FOUND)
            if assignment.work_status not in ("NOT_STARTED", "ON_THE_WAY"):
                return Response({"success": False,
                                 "message": "The caretaker has already started the work."},
                                status=status.HTTP_400_BAD_REQUEST)

            assignment.customer_decision = "ACCEPTED" if decision == "ACCEPT" else "REJECTED"
            assignment.customer_decision_at = timezone.now()
            assignment.customer_remarks = reason
            if decision == "REJECT":
                assignment.status = "CUSTOMER_REJECTED"
                if care_request.status in ("ASSIGNED", "IN_PROGRESS"):
                    care_request.status = "APPROVED"
                    care_request.save(update_fields=["status", "updated_at"])
            assignment.save()

        if care_request.handled_by_id:
            from apps.notifications.signals import notify
            who = assignment.caretaker.get_full_name() or assignment.caretaker.email
            notify([care_request.handled_by_id],
                   "Customer accepted caretaker" if decision == "ACCEPT"
                   else "Customer rejected caretaker",
                   f"Request #{care_request.id}: {who}"
                   + (f" - {reason}" if reason else "")
                   + ("" if decision == "ACCEPT" else ". Please assign another caretaker."),
                   "ASSIGNMENT", assignment.id)
        if decision == "REJECT":
            from apps.notifications.signals import notify
            notify([assignment.caretaker_id], "Job cancelled by customer",
                   f"The customer chose another caretaker for request #{care_request.id}.",
                   "ASSIGNMENT", assignment.id)
        return Response({
            "success": True,
            "message": "Caretaker accepted." if decision == "ACCEPT"
            else "Caretaker rejected. The admin will send another caretaker.",
            "data": CareRequestSerializer(care_request, context={"request": request}).data,
            "assignment": AssignmentSerializer(assignment, context={"request": request}).data,
        })
