from django.utils import timezone
from django.shortcuts import get_object_or_404
from django.db import transaction

from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework import status
from rest_framework.permissions import IsAuthenticated

from .models import Assignment
from .serializers import AssignmentSerializer
from apps.care_requests.models import CareRequest


def is_admin(user):
    return user.role in ["SUPER_ADMIN", "CARETAKER_ADMIN"]


class CreateAssignmentAPIView(APIView):
    permission_classes = [IsAuthenticated]

    # Caretaker Admin Panel / Super Admin Panel
    def post(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can create assignment."
            }, status=status.HTTP_403_FORBIDDEN)

        serializer = AssignmentSerializer(data=request.data, context={"request": request})

        if not serializer.is_valid():
            return Response({
                "success": False,
                "message": "Validation failed.",
                "errors": serializer.errors
            }, status=status.HTTP_400_BAD_REQUEST)

        care_request = serializer.validated_data.get("care_request")

        if not care_request:
            return Response({
                "success": False,
                "message": "Valid care_request is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        with transaction.atomic():

            care_request = CareRequest.objects.select_for_update().filter(
                id=care_request.id
            ).first()

            if not care_request:
                return Response({
                    "success": False,
                    "message": "Care request not found."
                }, status=status.HTTP_404_NOT_FOUND)

            # A caretaker admin works only on requests they accepted and
            # only with caretakers of their own team.
            if request.user.role == "CARETAKER_ADMIN":
                from apps.caretakers.team import in_team
                if care_request.handled_by_id and care_request.handled_by_id != request.user.id:
                    return Response({
                        "success": False,
                        "message": "This request was accepted by another caretaker admin."
                    }, status=status.HTTP_403_FORBIDDEN)
                caretaker = serializer.validated_data.get("caretaker")
                if caretaker and not in_team(request.user, caretaker.id):
                    return Response({
                        "success": False,
                        "message": "You can assign only caretakers of your team."
                    }, status=status.HTTP_403_FORBIDDEN)
                if not care_request.handled_by_id:
                    care_request.handled_by = request.user
                    care_request.handled_at = timezone.now()

            # A request can be sent to several caretakers; the first one
            # who accepts gets it.
            if care_request.status not in ["APPROVED", "ASSIGNED"]:
                return Response({
                    "success": False,
                    "message": "Only APPROVED care requests can be assigned.",
                    "current_status": care_request.status
                }, status=status.HTTP_400_BAD_REQUEST)

            active = Assignment.objects.filter(
                care_request=care_request,
                is_active=True,
            )

            if active.filter(status__in=["ACCEPTED", "COMPLETED"]).exists():
                return Response({
                    "success": False,
                    "message": "A caretaker has already accepted this request."
                }, status=status.HTTP_400_BAD_REQUEST)

            # One caretaker at a time: assign again only after a rejection.
            if active.filter(status="ASSIGNED").exists():
                return Response({
                    "success": False,
                    "message": "This request is already assigned. Wait for the caretaker to accept or reject it."
                }, status=status.HTTP_400_BAD_REQUEST)

            if active.filter(
                status="ASSIGNED",
                caretaker=serializer.validated_data.get("caretaker")
            ).exists():
                return Response({
                    "success": False,
                    "message": "This caretaker is already assigned to this request."
                }, status=status.HTTP_400_BAD_REQUEST)

            assignment = serializer.save(
                assigned_by=request.user,
                care_request=care_request,
                status="ASSIGNED"
            )

            care_request.status = "ASSIGNED"
            care_request.save(update_fields=[
                "status", "handled_by", "handled_at", "updated_at"])

        return Response({
            "success": True,
            "message": "Assignment created and care request status updated to ASSIGNED.",
            "data": AssignmentSerializer(assignment, context={"request": request}).data
        }, status=status.HTTP_201_CREATED)


class AllAssignmentsAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can view all assignments."
            }, status=status.HTTP_403_FORBIDDEN)

        assignments = Assignment.objects.filter(
            is_active=True
        ).select_related("care_request", "caretaker", "assigned_by")

        serializer = AssignmentSerializer(assignments, many=True, context={"request": request})

        return Response({
            "success": True,
            "message": "Assignments fetched successfully.",
            "count": assignments.count(),
            "data": serializer.data
        })


class AssignmentDetailAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can view assignment details."
            }, status=status.HTTP_403_FORBIDDEN)

        assignment = get_object_or_404(
            Assignment.objects.select_related(
                "care_request", "caretaker", "assigned_by"
            ),
            id=request.data.get("assignment_id"),
            is_active=True
        )

        return Response({
            "success": True,
            "message": "Assignment details fetched successfully.",
            "data": AssignmentSerializer(assignment, context={"request": request}).data
        })


class UpdateAssignmentAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can update assignment."
            }, status=status.HTTP_403_FORBIDDEN)

        assignment = get_object_or_404(
            Assignment,
            id=request.data.get("assignment_id"),
            is_active=True
        )

        if "status" in request.data:
            return Response({
                "success": False,
                "message": "Use Accept/Reject APIs for assignment status changes."
            }, status=status.HTTP_400_BAD_REQUEST)

        data = request.data.copy()
        data.pop("assignment_id", None)

        serializer = AssignmentSerializer(
            assignment,
            data=data,
            partial=True, context={"request": request})

        if serializer.is_valid():
            serializer.save()

            return Response({
                "success": True,
                "message": "Assignment updated successfully.",
                "data": serializer.data
            })

        return Response({
            "success": False,
            "message": "Validation failed.",
            "errors": serializer.errors
        }, status=status.HTTP_400_BAD_REQUEST)


class DeleteAssignmentAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can delete assignment."
            }, status=status.HTTP_403_FORBIDDEN)

        with transaction.atomic():

            assignment = get_object_or_404(
                Assignment.objects.select_for_update(),
                id=request.data.get("assignment_id"),
                is_active=True
            )

            if assignment.status == "ACCEPTED":
                return Response({
                    "success": False,
                    "message": "Accepted assignment cannot be deleted."
                }, status=status.HTTP_400_BAD_REQUEST)

            care_request = CareRequest.objects.select_for_update().filter(
                id=assignment.care_request_id
            ).first()

            assignment.is_active = False
            assignment.save(update_fields=["is_active", "updated_at"])

            if (
                care_request
                and care_request.status == "ASSIGNED"
                and assignment.status == "ASSIGNED"
            ):
                care_request.status = "APPROVED"
                care_request.save(update_fields=["status", "updated_at"])

        return Response({
            "success": True,
            "message": "Assignment deactivated successfully."
        })


class MyAssignmentsAPIView(APIView):
    permission_classes = [IsAuthenticated]

    # Caretaker Mobile App
    def get(self, request):
        return self.post(request)

    def post(self, request):

        if request.user.role != "CARETAKER":
            return Response({
                "success": False,
                "message": "Only Caretaker can view own assignments."
            }, status=status.HTTP_403_FORBIDDEN)

        assignments = Assignment.objects.filter(
            caretaker=request.user,
            is_active=True
        ).select_related(
            "care_request", "care_request__patient", "care_request__service",
            "care_request__address", "care_request__customer", "caretaker"
        )

        # Optional filters for the caretaker's job list.
        data = request.data if hasattr(request.data, "get") else {}

        def param(key):
            value = request.query_params.get(key) or data.get(key)
            return str(value).strip() if value not in (None, "") else None

        if param("status"):
            wanted = [x.strip().upper() for x in param("status").split(",") if x.strip()]
            assignments = assignments.filter(status__in=wanted)
        if param("work_status"):
            assignments = assignments.filter(work_status=param("work_status").upper())
        if param("care_basis"):
            assignments = assignments.filter(care_request__care_basis=param("care_basis").upper())
        if param("care_location"):
            assignments = assignments.filter(
                care_request__care_location=param("care_location").upper())
        if param("date_from"):
            assignments = assignments.filter(care_request__preferred_date__gte=param("date_from"))
        if param("date_to"):
            assignments = assignments.filter(care_request__preferred_date__lte=param("date_to"))
        if param("search"):
            from django.db.models import Q
            term = param("search")
            assignments = assignments.filter(
                Q(care_request__patient__patient_name__icontains=term)
                | Q(care_request__service__name__icontains=term)
                | Q(care_request__address__city__icontains=term))

        serializer = AssignmentSerializer(assignments, many=True, context={"request": request})

        return Response({
            "success": True,
            "message": "My assignments fetched successfully.",
            "count": assignments.count(),
            "data": serializer.data
        })


class AcceptAssignmentAPIView(APIView):
    permission_classes = [IsAuthenticated]

    # Caretaker Mobile App
    def post(self, request):

        if request.user.role != "CARETAKER":
            return Response({
                "success": False,
                "message": "Only Caretaker can accept assignment."
            }, status=status.HTTP_403_FORBIDDEN)

        with transaction.atomic():

            assignment = get_object_or_404(
                Assignment.objects.select_for_update(),
                id=request.data.get("assignment_id"),
                caretaker=request.user,
                is_active=True
            )

            if assignment.status != "ASSIGNED":
                return Response({
                    "success": False,
                    "message": "Only assigned requests can be accepted."
                }, status=status.HTTP_400_BAD_REQUEST)

            care_request = CareRequest.objects.select_for_update().filter(
                id=assignment.care_request_id
            ).first()

            already_taken = Assignment.objects.filter(
                care_request_id=assignment.care_request_id,
                is_active=True,
                status__in=["ACCEPTED", "COMPLETED"],
            ).exclude(id=assignment.id).exists()

            if already_taken or not care_request or care_request.status != "ASSIGNED":
                assignment.status = "TAKEN"
                assignment.save(update_fields=["status", "updated_at"])
                return Response({
                    "success": False,
                    "message": "Another caretaker has already accepted this request.",
                    "data": AssignmentSerializer(assignment, context={"request": request}).data
                }, status=status.HTTP_409_CONFLICT)

            assignment.status = "ACCEPTED"
            assignment.responded_at = timezone.now()
            assignment.caretaker_remarks = request.data.get(
                "caretaker_remarks", ""
            )
            assignment.save()

            # Everyone else who got the same request now sees "Accepted".
            Assignment.objects.filter(
                care_request_id=assignment.care_request_id,
                is_active=True,
                status="ASSIGNED",
            ).exclude(id=assignment.id).update(
                status="TAKEN", updated_at=timezone.now()
            )

            care_request.status = "IN_PROGRESS"
            care_request.save(update_fields=["status", "updated_at"])

        return Response({
            "success": True,
            "message": "Assignment accepted. Care request status updated to IN_PROGRESS.",
            "data": AssignmentSerializer(assignment, context={"request": request}).data
        })


class RejectAssignmentAPIView(APIView):
    permission_classes = [IsAuthenticated]

    # Caretaker Mobile App
    def post(self, request):

        if request.user.role != "CARETAKER":
            return Response({
                "success": False,
                "message": "Only Caretaker can reject assignment."
            }, status=status.HTTP_403_FORBIDDEN)

        with transaction.atomic():

            assignment = get_object_or_404(
                Assignment.objects.select_for_update(),
                id=request.data.get("assignment_id"),
                caretaker=request.user,
                is_active=True
            )

            if assignment.status != "ASSIGNED":
                return Response({
                    "success": False,
                    "message": "Only assigned requests can be rejected."
                }, status=status.HTTP_400_BAD_REQUEST)

            care_request = CareRequest.objects.select_for_update().filter(
                id=assignment.care_request_id
            ).first()

            assignment.status = "REJECTED"
            assignment.responded_at = timezone.now()
            assignment.caretaker_remarks = request.data.get(
                "caretaker_remarks", ""
            )
            assignment.save()

            still_waiting = Assignment.objects.filter(
                care_request_id=assignment.care_request_id,
                is_active=True,
                status="ASSIGNED",
            ).exists()

            if care_request and care_request.status == "ASSIGNED" and not still_waiting:
                care_request.status = "APPROVED"
                care_request.save(update_fields=["status", "updated_at"])

        return Response({
            "success": True,
            "message": "Assignment rejected. Care request is available for reassignment.",
            "data": AssignmentSerializer(assignment, context={"request": request}).data
        })


class FilterAssignmentByCaretakerAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can filter assignments."
            }, status=status.HTTP_403_FORBIDDEN)

        assignments = Assignment.objects.filter(
            caretaker_id=request.data.get("caretaker_id"),
            is_active=True
        ).select_related("care_request", "caretaker")

        serializer = AssignmentSerializer(assignments, many=True, context={"request": request})

        return Response({
            "success": True,
            "message": "Assignments filtered successfully.",
            "count": assignments.count(),
            "data": serializer.data
        })


class FilterAssignmentByStatusAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can filter assignments."
            }, status=status.HTTP_403_FORBIDDEN)

        assignments = Assignment.objects.filter(
            status=request.data.get("status"),
            is_active=True
        ).select_related("care_request", "caretaker")

        serializer = AssignmentSerializer(assignments, many=True, context={"request": request})

        return Response({
            "success": True,
            "message": "Assignments filtered successfully.",
            "count": assignments.count(),
            "data": serializer.data
        })

# Customer: assignments (caretaker visits) for my own care requests.
# Used to rate a caretaker or raise a complaint without typing IDs.
class CustomerAssignmentsAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if request.user.role != "CUSTOMER":
            return Response({
                "success": False,
                "message": "Only Customer can view these assignments."
            }, status=status.HTTP_403_FORBIDDEN)

        assignments = Assignment.objects.filter(
            care_request__customer=request.user,
            is_active=True
        ).select_related("care_request", "caretaker")

        return Response({
            "success": True,
            "message": "Assignments fetched successfully.",
            "count": assignments.count(),
            "data": AssignmentSerializer(assignments, many=True, context={"request": request}).data
        })



# ---------- Caretaker: update work status of an accepted job ----------
class UpdateWorkStatusAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if request.user.role != "CARETAKER":
            return Response({"success": False,
                             "message": "Only Caretaker can update work status."},
                            status=status.HTTP_403_FORBIDDEN)
        new = str(request.data.get("work_status") or "").upper()
        valid = [c[0] for c in Assignment.WORK_STATUS_CHOICES]
        if new not in valid:
            return Response({"success": False, "message": "Invalid work_status.",
                             "valid": valid}, status=status.HTTP_400_BAD_REQUEST)
        with transaction.atomic():
            assignment = get_object_or_404(
                Assignment.objects.select_for_update(),
                id=request.data.get("assignment_id"),
                caretaker=request.user, is_active=True)
            if assignment.status != "ACCEPTED":
                return Response({"success": False,
                                 "message": "Only accepted jobs can be updated."},
                                status=status.HTTP_400_BAD_REQUEST)
            order = valid.index
            if order(new) < order(assignment.work_status):
                return Response({"success": False,
                                 "message": "Work status cannot go back."},
                                status=status.HTTP_400_BAD_REQUEST)
            assignment.work_status = new
            assignment.work_notes = request.data.get("work_notes") or assignment.work_notes
            assignment.work_updated_at = timezone.now()
            care_request = assignment.care_request
            if new == "COMPLETED":
                assignment.status = "COMPLETED"   # creates the caretaker payout
                care_request.status = "COMPLETED"
            elif new in ("REACHED", "IN_PROGRESS"):
                care_request.status = "IN_PROGRESS"
            assignment.save()
            care_request.save(update_fields=["status", "updated_at"])
        if care_request.handled_by_id:
            from apps.notifications.signals import notify, request_label
            notify([care_request.handled_by_id], "Work status updated",
                   f"{request.user.get_full_name() or request.user.email}: "
                   f"{assignment.get_work_status_display()} ({request_label(care_request)}).",
                   "ASSIGNMENT", assignment.id)
        return Response({"success": True,
                         "message": f"Status: {assignment.get_work_status_display()}",
                         "data": AssignmentSerializer(assignment, context={"request": request}).data})


# ---------- Caretaker admin: work of my team ----------
class TeamAssignmentsAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if not is_admin(request.user):
            return Response({"success": False, "message": "Only Admin."},
                            status=status.HTTP_403_FORBIDDEN)
        from apps.caretakers.team import team_user_ids
        qs = Assignment.objects.filter(is_active=True).select_related(
            "care_request", "care_request__patient", "care_request__service",
            "care_request__address", "care_request__customer", "caretaker")
        if request.user.role == "CARETAKER_ADMIN":
            qs = qs.filter(caretaker_id__in=team_user_ids(request.user))
        for key, field in [("caretaker_id", "caretaker_id"), ("status", "status"),
                           ("work_status", "work_status")]:
            if request.data.get(key):
                qs = qs.filter(**{field: request.data[key]})
        return Response({"success": True, "count": qs.count(),
                         "data": AssignmentSerializer(qs, many=True, context={"request": request}).data})
