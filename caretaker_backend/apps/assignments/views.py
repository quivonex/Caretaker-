from django.utils import timezone
from django.shortcuts import get_object_or_404
from django.db import IntegrityError, transaction
from django.db.models import Prefetch

from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework import status
from rest_framework.permissions import IsAuthenticated

from .models import Assignment
from .serializers import AssignmentSerializer
from apps.care_requests.models import CareRequest
from apps.care_requests.scheduling import busy_caretakers, clash_label, job_last_day
from apps.caretakers.team import in_team, is_caretaker_admin, own_assignments


from apps.common.params import read_id
from apps.common.pagination import paginate
def is_admin(user):
    return user.role in ["SUPER_ADMIN", "CARETAKER_ADMIN"]


def _caretaker_ids(data):
    """caretakers=[1, 2] / "1,2" (several at once) or caretaker=1."""
    raw = data.get("caretakers")
    if hasattr(data, "getlist") and len(data.getlist("caretakers")) > 1:
        raw = data.getlist("caretakers")
    if raw in (None, "", []):
        raw = data.get("caretaker")
    if isinstance(raw, str):
        raw = [x for x in raw.replace("[", "").replace("]", "").split(",") if x.strip()]
    elif not isinstance(raw, (list, tuple)):
        raw = [raw] if raw not in (None, "") else []
    ids = []
    for x in raw:
        try:
            value = int(str(x).strip())
        except (TypeError, ValueError):
            raise ValueError(f"Invalid caretaker id: {x}")
        if value not in ids:
            ids.append(value)
    return ids


class CreateAssignmentAPIView(APIView):
    """Send an approved care request to one or more caretakers at once
    (caretakers=[ids]). The first caretaker who accepts gets the job.

    Refused when the request's start date / time has already passed, and
    for caretakers who already accepted another request at the same date
    and time."""
    permission_classes = [IsAuthenticated]

    # Caretaker Admin Panel / Super Admin Panel
    def post(self, request):
        from django.contrib.auth import get_user_model
        from apps.care_requests.scheduling import (
            busy_caretakers, clash_label, request_start_error)

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can create assignment."
            }, status=status.HTTP_403_FORBIDDEN)

        try:
            caretaker_ids = _caretaker_ids(request.data)
        except ValueError as error:
            return Response({"success": False, "message": str(error)},
                            status=status.HTTP_400_BAD_REQUEST)
        if not caretaker_ids:
            return Response({
                "success": False,
                "message": "Select at least one caretaker.",
                "errors": {"caretaker": ["Select at least one caretaker."]},
            }, status=status.HTTP_400_BAD_REQUEST)

        care_request_id = read_id(request.data, "care_request")
        if not care_request_id:
            return Response({
                "success": False,
                "message": "Valid care_request is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        notes = request.data.get("admin_notes") or ""

        with transaction.atomic():

            care_request = CareRequest.objects.select_for_update().filter(
                id=care_request_id
            ).first()

            if not care_request:
                return Response({
                    "success": False,
                    "message": "Care request not found."
                }, status=status.HTTP_404_NOT_FOUND)

            caretakers = {
                u.id: u for u in get_user_model().objects.filter(
                id__in=caretaker_ids, role="CARETAKER", is_active=True,
                caretaker_profile__is_active=True,
                caretaker_profile__verification_status="VERIFIED")
            }
            missing = [i for i in caretaker_ids if i not in caretakers]
            if missing:
                return Response({
                    "success": False,
                    "message": "Caretaker not found or not active.",
                    "errors": {"caretaker": [f"Invalid caretaker: {i}" for i in missing]},
                }, status=status.HTTP_400_BAD_REQUEST)

            # A caretaker admin works only on requests they accepted and
            # only with caretakers of their own team.
            if request.user.role == "CARETAKER_ADMIN":
                from apps.caretakers.team import team_user_ids
                if care_request.handled_by_id and care_request.handled_by_id != request.user.id:
                    return Response({
                        "success": False,
                        "message": "This request was accepted by another caretaker admin."
                    }, status=status.HTTP_403_FORBIDDEN)
                team = set(team_user_ids(request.user))
                if any(i not in team for i in caretaker_ids):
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

            # No assigning for a date / time that has already gone.
            past = request_start_error(care_request)
            if past:
                return Response({
                    "success": False,
                    "message": f"This request starts in the past. {past} "
                               "Ask the customer to change the date first.",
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

            waiting = set(active.filter(
                status="ASSIGNED", caretaker_id__in=caretaker_ids
            ).values_list("caretaker_id", flat=True))
            if waiting:
                names = ", ".join(
                    caretakers[i].get_full_name() or caretakers[i].email for i in waiting)
                return Response({
                    "success": False,
                    "message": f"Already assigned to: {names}.",
                }, status=status.HTTP_400_BAD_REQUEST)

            busy = busy_caretakers(care_request, caretaker_ids)
            if busy:
                lines = [
                    f"{caretakers[i].get_full_name() or caretakers[i].email} "
                    f"already accepted {clash_label(other)}"
                    for i, other in busy.items()
                ]
                return Response({
                    "success": False,
                    "message": "Busy at this date and time: " + "; ".join(lines) + ".",
                    "busy_caretakers": list(busy.keys()),
                }, status=status.HTTP_400_BAD_REQUEST)

            created = []
            for i in caretaker_ids:
                assignment = Assignment.objects.create(
                    care_request=care_request,
                    caretaker=caretakers[i],
                    assigned_by=request.user,
                    status="ASSIGNED",
                    admin_notes=notes,
                )
                created.append(assignment)
                from apps.audit_logs.helpers import log_action
                log_action(request, "ASSIGN", "ASSIGNMENTS", assignment,
                           "Caretaker assigned to care request.")

            care_request.status = "ASSIGNED"
            care_request.save(update_fields=[
                "status", "handled_by", "handled_at", "updated_at"])

        data = AssignmentSerializer(
            created, many=True, context={"request": request}).data
        return Response({
            "success": True,
            "message": (
                "Assignment created and care request status updated to ASSIGNED."
                if len(created) == 1 else
                f"Request sent to {len(created)} caretakers. "
                "The first one who accepts gets it."),
            "count": len(created),
            # One caretaker: the assignment, as before. Several: a list.
            "data": data[0] if len(data) == 1 else data,
        }, status=status.HTTP_201_CREATED)


class CaretakerCandidatesAPIView(APIView):
    """Caretakers an admin can send a care request to, nearest to the
    request's location first. Caretakers who already accepted another
    request at the same date / time are listed with busy=true and
    selectable=false."""
    permission_classes = [IsAuthenticated]

    def post(self, request):
        from apps.caretakers.team import team_profiles
        from apps.care_requests.scheduling import request_start_error
        from .nearby import caretaker_candidates

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can view caretakers for a request."
            }, status=status.HTTP_403_FORBIDDEN)

        care_request = get_object_or_404(
            CareRequest.objects.select_related("address", "care_center"),
            id=read_id(request.data, "care_request", required=False)
            or read_id(request.data, "request_id", required=False),
        )
        if (request.user.role == "CARETAKER_ADMIN" and care_request.handled_by_id
                and care_request.handled_by_id != request.user.id):
            return Response({
                "success": False,
                "message": "This request was accepted by another caretaker admin."
            }, status=status.HTTP_403_FORBIDDEN)

        profiles = team_profiles(request.user).filter(
            is_active=True, verification_status="VERIFIED",
            user__is_active=True, user__role="CARETAKER",
        ).select_related("user", "village", "taluka", "district")
        result = caretaker_candidates(care_request, profiles)
        result["start_error"] = request_start_error(care_request)
        return Response({
            "success": True,
            "message": "Caretakers fetched successfully.",
            "count": len(result["caretakers"]),
            "data": result,
        })


class AllAssignmentsAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can view all assignments."
            }, status=status.HTTP_403_FORBIDDEN)

        from apps.ratings.models import Rating
        assignments = own_assignments(request.user, Assignment.objects.filter(
            is_active=True
        )).select_related(
            "care_request", "care_request__patient", "care_request__service",
            "care_request__address", "care_request__customer",
            "caretaker", "caretaker__caretaker_profile", "assigned_by",
        ).prefetch_related(
            Prefetch(
                "caretaker__received_ratings",
                queryset=Rating.objects.filter(is_active=True),
                to_attr="_active_ratings",
            ),
        )
        assignments, total = paginate(request, assignments)

        serializer = AssignmentSerializer(assignments, many=True, context={"request": request})

        return Response({
            "success": True,
            "message": "Assignments fetched successfully.",
            "count": total,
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
            own_assignments(request.user, Assignment.objects.select_related(
                "care_request", "caretaker", "assigned_by"
            )),
            id=read_id(request.data, "assignment_id"),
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
            own_assignments(request.user, Assignment.objects.all()),
            id=read_id(request.data, "assignment_id"),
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
            # A caretaker admin cannot give the job to another team's
            # caretaker or move it to another admin's request.
            if is_caretaker_admin(request.user):
                caretaker = serializer.validated_data.get("caretaker")
                if (caretaker and caretaker.id != assignment.caretaker_id
                        and not in_team(request.user, caretaker.id)):
                    return Response({
                        "success": False,
                        "message": "You can assign only caretakers of your team."
                    }, status=status.HTTP_403_FORBIDDEN)
                care_request = serializer.validated_data.get("care_request")
                if (care_request and care_request.id != assignment.care_request_id
                        and care_request.handled_by_id != request.user.id):
                    return Response({
                        "success": False,
                        "message": "This request was not accepted by you."
                    }, status=status.HTTP_403_FORBIDDEN)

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

            get_object_or_404(
                own_assignments(request.user, Assignment.objects.all()),
                id=read_id(request.data, "assignment_id"),
                is_active=True
            )
            assignment = get_object_or_404(
                Assignment.objects.select_for_update(),
                id=read_id(request.data, "assignment_id"),
                is_active=True
            )

            if assignment.status in ("ACCEPTED", "COMPLETED"):
                return Response({
                    "success": False,
                    "message": "Accepted or completed assignment cannot be deleted."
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
                and not Assignment.objects.filter(
                    care_request=care_request, is_active=True,
                    status__in=["ASSIGNED", "ACCEPTED"]).exists()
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

            from apps.accounts.models import User
            assignment_stub = get_object_or_404(
                Assignment.objects.filter(
                    caretaker=request.user, is_active=True),
                id=read_id(request.data, "assignment_id"))

            User.objects.select_for_update().get(id=request.user.id)

            care_request = get_object_or_404(
                CareRequest.objects.select_for_update(),
                id=assignment_stub.care_request_id)

            assignment = get_object_or_404(
                Assignment.objects.select_for_update(),
                id=read_id(request.data, "assignment_id"),
                caretaker=request.user,
                is_active=True
            )

            if assignment.status != "ASSIGNED":
                return Response({
                    "success": False,
                    "message": "Only assigned requests can be accepted."
                }, status=status.HTTP_400_BAD_REQUEST)

            already_taken = Assignment.objects.filter(
                care_request_id=assignment.care_request_id,
                is_active=True,
                status__in=["ACCEPTED", "COMPLETED"],
            ).exclude(id=assignment.id).exists()

            if already_taken or not care_request or care_request.status != "ASSIGNED":
                assignment.status = "TAKEN"
                assignment.save(update_fields=["status", "updated_at"])
                from apps.audit_logs.helpers import log_action
                log_action(request, "ASSIGN", "ASSIGNMENTS", assignment,
                           "Assignment accepted.")
                return Response({
                    "success": False,
                    "message": "Another caretaker has already accepted this request.",
                    "data": AssignmentSerializer(assignment, context={"request": request}).data
                }, status=status.HTTP_409_CONFLICT)

            busy = busy_caretakers(care_request, [request.user.id])
            if busy:
                return Response({
                    "success": False,
                    "message": "You are already busy at this date and time.",
                    "clash_label": clash_label(next(iter(busy.values()))),
                }, status=status.HTTP_409_CONFLICT)

            assignment.status = "ACCEPTED"
            assignment.responded_at = timezone.now()
            assignment.caretaker_remarks = request.data.get(
                "caretaker_remarks", ""
            )
            try:
                assignment.save()
            except IntegrityError:
                transaction.set_rollback(True)
                return Response({
                    "success": False,
                    "message": "This assignment was already accepted."
                }, status=status.HTTP_400_BAD_REQUEST)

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
                id=read_id(request.data, "assignment_id"),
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

        assignments = own_assignments(request.user, Assignment.objects.filter(
            caretaker_id=read_id(request.data, "caretaker_id"),
            is_active=True
        )).select_related("care_request", "caretaker")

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

        assignments = own_assignments(request.user, Assignment.objects.filter(
            status=request.data.get("status"),
            is_active=True
        )).select_related("care_request", "caretaker")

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
                id=read_id(request.data, "assignment_id"),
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
            # Completing closes the whole job and creates the full payout.
            last_day = job_last_day(assignment.care_request)
            if new == "COMPLETED" and timezone.localdate() < last_day:
                return Response({
                    "success": False,
                    "message": "This job runs until "
                               f"{last_day.strftime('%d %b %Y')}. It can be "
                               "completed on the last day."},
                    status=status.HTTP_400_BAD_REQUEST)
            if new == "COMPLETED":
                from apps.attendance.models import Attendance
                if not Attendance.objects.filter(
                    assignment=assignment, status="PRESENT").exists():
                    return Response({
                        "success": False,
                        "message": "A PRESENT attendance row is required before completion."
                    }, status=status.HTTP_400_BAD_REQUEST)
            if new == "IN_PROGRESS" and timezone.localdate() < assignment.care_request.preferred_date:
                return Response({
                    "success": False,
                    "message": "The job cannot start before its preferred date."
                }, status=status.HTTP_400_BAD_REQUEST)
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
