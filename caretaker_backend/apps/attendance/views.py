
from datetime import timedelta
from decimal import Decimal

from django.db.models import Q
from django.db import transaction
from django.utils import timezone
from django.shortcuts import get_object_or_404

from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework import status
from rest_framework.permissions import IsAuthenticated
from apps.service_tracking.models import ServiceTracking
from .geo import LocationError, read_location, read_photo
from .models import Attendance
from .serializers import AttendanceSerializer
from apps.assignments.models import Assignment
from apps.care_requests.scheduling import job_last_day


from apps.common.params import read_id
from apps.common.pagination import paginate
def is_admin(user):
    return user.role in ["SUPER_ADMIN", "CARETAKER_ADMIN"]


def own_attendance(user, queryset):
    """Caretaker admins see attendance for their team or handled jobs."""
    if user.role != "CARETAKER_ADMIN":
        return queryset
    from apps.caretakers.team import own_assignments, team_user_ids
    return queryset.filter(
        Q(caretaker_id__in=team_user_ids(user))
        | Q(assignment__in=own_assignments(user, Assignment.objects.all()))
    )


# 1. CARETAKER CHECK-IN API
class CheckInAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if request.user.role != "CARETAKER":
            return Response({
                "success": False,
                "message": "Only Caretaker can check-in."
            }, status=status.HTTP_403_FORBIDDEN)

        assignment_id = read_id(request.data, "assignment")

        try:
            lat, lng, accuracy, place = read_location(request.data, "check_in")
            photo = read_photo(request.FILES, "check_in_photo")
        except LocationError as exc:
            return Response({
                "success": False,
                "message": str(exc)
            }, status=status.HTTP_400_BAD_REQUEST)

        with transaction.atomic():
            from apps.accounts.models import User
            User.objects.select_for_update().get(id=request.user.id)
            assignment = None
            if assignment_id:
                assignment = get_object_or_404(
                    Assignment.objects.select_for_update(),
                    id=assignment_id,
                    caretaker=request.user,
                )
                if assignment.status != "ACCEPTED":
                    return Response({
                        "success": False,
                        "message": "You must accept the assignment before check-in."
                    }, status=status.HTTP_400_BAD_REQUEST)

            now = timezone.localtime()
            today = now.date()
            service_date = today
            if assignment:
                cr = assignment.care_request
                if cr.time_to and cr.time_from and cr.time_to <= cr.time_from:
                    if now.time() < cr.time_to:
                        service_date = today - timedelta(days=1)
                if service_date < cr.preferred_date or service_date > job_last_day(cr):
                    return Response({"success": False,
                                     "message": "Check-in is outside this booking."},
                                    status=status.HTTP_400_BAD_REQUEST)

            existing = Attendance.objects.filter(
                caretaker=request.user,
                attendance_date=service_date,
                assignment=assignment
            ).first()
            if existing:
                return Response({
                    "success": False,
                    "message": "Attendance already exists for this assignment today."
                }, status=status.HTTP_400_BAD_REQUEST)
            attendance = Attendance.objects.create(
                caretaker=request.user,
                assignment=assignment,
                attendance_date=service_date,
                check_in=now,
                status="PRESENT",
                check_in_location=place or f"{lat}, {lng}",
                check_in_latitude=lat,
                check_in_longitude=lng,
                check_in_accuracy=accuracy,
                check_in_photo=photo,
                remarks=request.data.get("remarks")
            )

        return Response({
            "success": True,
            "message": "Check-in successful.",
            "data": AttendanceSerializer(attendance).data
        }, status=status.HTTP_201_CREATED)


# 2. CARETAKER CHECK-OUT API
class CheckOutAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        if request.user.role != "CARETAKER":
            return Response({
                "success": False,
                "message": "Only Caretaker can check-out."
            }, status=status.HTTP_403_FORBIDDEN)

        attendance_id = read_id(request.data, "attendance_id")

        if not attendance_id:
            return Response({
                "success": False,
                "message": "attendance_id is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        attendance = get_object_or_404(
            Attendance,
            id=attendance_id,
            caretaker=request.user
        )

        if not attendance.check_in:
            return Response({
                "success": False,
                "message": "Check-in is required before check-out."
            }, status=status.HTTP_400_BAD_REQUEST)

        if attendance.check_out:
            return Response({
                "success": False,
                "message": "Already checked-out."
            }, status=status.HTTP_400_BAD_REQUEST)

        # Service चालू असेल तर आधी Service Complete करणे आवश्यक
        if attendance.assignment:
            tracking = ServiceTracking.objects.filter(
                assignment=attendance.assignment,
                service_date=attendance.attendance_date,
                status="IN_PROGRESS"
            ).first()

            if tracking:
                return Response({
                    "success": False,
                    "message": "Please complete the service before check-out."
                }, status=status.HTTP_400_BAD_REQUEST)

        try:
            lat, lng, accuracy, place = read_location(request.data, "check_out")
        except LocationError as exc:
            return Response({
                "success": False,
                "message": str(exc)
            }, status=status.HTTP_400_BAD_REQUEST)

        check_out_time = timezone.now()
        duration = check_out_time - attendance.check_in

        attendance.check_out = check_out_time
        hours = duration.total_seconds() / 3600
        limit = 24
        if attendance.assignment:
            cr = attendance.assignment.care_request
            if cr.time_from and cr.time_to:
                limit = ((cr.time_to.hour * 60 + cr.time_to.minute)
                         - (cr.time_from.hour * 60 + cr.time_from.minute))
                if limit <= 0:
                    limit += 24 * 60
                limit /= 60
        capped = min(hours, limit)
        attendance.working_hours = Decimal(str(round(capped, 2)))
        if hours > limit:
            note = "Working hours capped to the shift length."
            attendance.remarks = f"{attendance.remarks or ''} {note}".strip()
        attendance.check_out_location = place or f"{lat}, {lng}"
        attendance.check_out_latitude = lat
        attendance.check_out_longitude = lng
        attendance.check_out_accuracy = accuracy
        if request.FILES.get("check_out_photo"):
            try:
                attendance.check_out_photo = read_photo(
                    request.FILES, "check_out_photo")
            except LocationError as exc:
                return Response({
                    "success": False,
                    "message": str(exc)
                }, status=status.HTTP_400_BAD_REQUEST)

        attendance.save()

        return Response({
            "success": True,
            "message": "Check-out successful.",
            "data": AttendanceSerializer(attendance).data
        }, status=status.HTTP_200_OK)

# 3. MY ATTENDANCE API - CARETAKER
class MyAttendanceAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if request.user.role != "CARETAKER":
            return Response({
                "success": False,
                "message": "Only Caretaker can view own attendance."
            }, status=status.HTTP_403_FORBIDDEN)

        queryset = Attendance.objects.filter(
            caretaker=request.user
        )

        attendance_date = request.data.get("attendance_date")

        if attendance_date:
            queryset = queryset.filter(
                attendance_date=attendance_date
            )

        return Response({
            "success": True,
            "message": "My attendance fetched successfully.",
            "data": AttendanceSerializer(queryset, many=True).data
        }, status=status.HTTP_200_OK)


# 4. ALL ATTENDANCE API - ADMIN
class AllAttendanceAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can view all attendance."
            }, status=status.HTTP_403_FORBIDDEN)

        queryset = own_attendance(request.user, Attendance.objects.select_related(
            "caretaker", "assignment", "assignment__care_request",
            "assignment__care_request__patient",
            "assignment__care_request__service",
        ).all())
        queryset, total = paginate(request, queryset)

        return Response({
            "success": True,
            "message": "All attendance fetched successfully.",
            "count": total,
            "data": AttendanceSerializer(queryset, many=True).data
        }, status=status.HTTP_200_OK)


# 5. ATTENDANCE DETAIL API
class AttendanceDetailAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        attendance_id = read_id(request.data, "attendance_id")

        if not attendance_id:
            return Response({
                "success": False,
                "message": "attendance_id is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        queryset = own_attendance(request.user, Attendance.objects.all())

        if request.user.role == "CARETAKER":
            queryset = queryset.filter(caretaker=request.user)
        elif not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Permission denied."
            }, status=status.HTTP_403_FORBIDDEN)

        attendance = get_object_or_404(
            queryset,
            id=attendance_id
        )

        return Response({
            "success": True,
            "message": "Attendance detail fetched successfully.",
            "data": AttendanceSerializer(attendance).data
        }, status=status.HTTP_200_OK)


# 6. UPDATE ATTENDANCE API - ADMIN
class UpdateAttendanceAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can update attendance."
            }, status=status.HTTP_403_FORBIDDEN)

        attendance_id = read_id(request.data, "attendance_id")

        if not attendance_id:
            return Response({
                "success": False,
                "message": "attendance_id is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        attendance = get_object_or_404(
            own_attendance(request.user, Attendance.objects.all()),
            id=attendance_id
        )

        serializer = AttendanceSerializer(
            attendance,
            data=request.data,
            partial=True
        )

        if serializer.is_valid():
            if request.user.role == "CARETAKER_ADMIN":
                from apps.caretakers.team import in_team
                caretaker = serializer.validated_data.get(
                    "caretaker", attendance.caretaker)
                if not in_team(request.user, caretaker.id):
                    return Response({"success": False,
                                     "message": "Caretaker is not in your team."},
                                    status=status.HTTP_403_FORBIDDEN)
            serializer.save()

            return Response({
                "success": True,
                "message": "Attendance updated successfully.",
                "data": serializer.data
            }, status=status.HTTP_200_OK)

        return Response({
            "success": False,
            "errors": serializer.errors
        }, status=status.HTTP_400_BAD_REQUEST)


# 7. DELETE ATTENDANCE API - ADMIN
class DeleteAttendanceAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can delete attendance."
            }, status=status.HTTP_403_FORBIDDEN)

        attendance_id = read_id(request.data, "attendance_id")

        if not attendance_id:
            return Response({
                "success": False,
                "message": "attendance_id is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        attendance = get_object_or_404(
            own_attendance(request.user, Attendance.objects.all()),
            id=attendance_id
        )

        attendance.delete()

        return Response({
            "success": True,
            "message": "Attendance deleted successfully."
        }, status=status.HTTP_200_OK)


# 8. FILTER ATTENDANCE BY DATE - ADMIN
class FilterAttendanceByDateAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can filter attendance."
            }, status=status.HTTP_403_FORBIDDEN)

        attendance_date = request.data.get("attendance_date")

        if not attendance_date:
            return Response({
                "success": False,
                "message": "attendance_date is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        queryset = own_attendance(request.user, Attendance.objects.filter(
            attendance_date=attendance_date
        ))

        return Response({
            "success": True,
            "message": "Attendance filtered by date.",
            "data": AttendanceSerializer(queryset, many=True).data
        }, status=status.HTTP_200_OK)


# 9. MONTHLY ATTENDANCE API - ADMIN
class MonthlyAttendanceAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can view monthly attendance."
            }, status=status.HTTP_403_FORBIDDEN)

        year = request.data.get("year")
        month = request.data.get("month")

        if not year or not month:
            return Response({
                "success": False,
                "message": "year and month are required."
            }, status=status.HTTP_400_BAD_REQUEST)

        try:
            year = int(year)
            month = int(month)

            if month < 1 or month > 12:
                raise ValueError

        except (ValueError, TypeError):
            return Response({
                "success": False,
                "message": "Provide a valid year and month."
            }, status=status.HTTP_400_BAD_REQUEST)

        queryset = own_attendance(request.user, Attendance.objects.filter(
            attendance_date__year=year,
            attendance_date__month=month
        ))

        return Response({
            "success": True,
            "message": "Monthly attendance fetched successfully.",
            "data": AttendanceSerializer(queryset, many=True).data
        }, status=status.HTTP_200_OK)


# 10. FILTER ATTENDANCE BY CARETAKER - ADMIN
class FilterAttendanceByCaretakerAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can filter by caretaker."
            }, status=status.HTTP_403_FORBIDDEN)

        caretaker_id = read_id(request.data, "caretaker_id")

        if not caretaker_id:
            return Response({
                "success": False,
                "message": "caretaker_id is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        queryset = own_attendance(request.user, Attendance.objects.filter(
            caretaker_id=caretaker_id,
            caretaker__role="CARETAKER"
        ))

        return Response({
            "success": True,
            "message": "Caretaker attendance fetched successfully.",
            "data": AttendanceSerializer(queryset, many=True).data
        }, status=status.HTTP_200_OK)


# ---------- Caretaker admin: attendance of my team, with filters ----------
class TeamAttendanceAPIView(APIView):
    """Filters (all optional): caretaker_id, date_from, date_to, status,
    with_location (true -> only rows with GPS), assignment_id."""
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if not is_admin(request.user):
            return Response({"success": False, "message": "Only Admin."},
                            status=status.HTTP_403_FORBIDDEN)
        from apps.caretakers.team import team_user_ids
        qs = own_attendance(request.user, Attendance.objects.select_related(
            "caretaker", "assignment__care_request__patient",
            "assignment__care_request__service")
        )
        d = request.data
        if d.get("caretaker_id"):
            qs = qs.filter(caretaker_id=d["caretaker_id"])
        if d.get("assignment_id"):
            qs = qs.filter(assignment_id=d["assignment_id"])
        if d.get("date_from"):
            qs = qs.filter(attendance_date__gte=d["date_from"])
        if d.get("date_to"):
            qs = qs.filter(attendance_date__lte=d["date_to"])
        if d.get("status"):
            qs = qs.filter(status=str(d["status"]).upper())
        if str(d.get("with_location", "")).lower() in ("1", "true", "yes"):
            qs = qs.filter(check_in_latitude__isnull=False)
        rows = AttendanceSerializer(qs, many=True, context={"request": request}).data
        hours = sum(float(r["working_hours"] or 0) for r in rows)
        return Response({
            "success": True,
            "count": len(rows),
            "summary": {
                "present": qs.filter(status="PRESENT").count(),
                "absent": qs.filter(status="ABSENT").count(),
                "total_hours": round(hours, 2),
            },
            "data": rows,
        })


# ---------- Day-by-day attendance of one booking (weekly / monthly care) ----------
def _booking_days(care_request, until=None):
    from datetime import timedelta
    start = care_request.preferred_date
    days = max(int(care_request.duration_days or 1), 1)
    last = start + timedelta(days=days - 1)
    if until is not None and until < last:
        last = until
    day = start
    while day <= last:
        yield day
        day += timedelta(days=1)


def _can_see_assignment(user, assignment):
    if user.role == "CARETAKER":
        return assignment.caretaker_id == user.id
    if user.role == "CUSTOMER":
        return assignment.care_request.customer_id == user.id
    if user.role == "CARETAKER_ADMIN":
        from apps.caretakers.team import in_team
        return (assignment.care_request.handled_by_id == user.id
                or in_team(user, assignment.caretaker_id))
    return user.role == "SUPER_ADMIN"


class AssignmentAttendanceAPIView(APIView):
    """GET ?assignment_id= : one row per day of the booking, from the
    start date to the end date (or today, whichever is first).
    Days with no check-in are ABSENT once they are over, NOT_MARKED today."""
    permission_classes = [IsAuthenticated]

    def get(self, request):
        assignment = get_object_or_404(
            Assignment.objects.select_related("care_request"),
            id=read_id(request.query_params, "assignment_id", required=False)
            or read_id(request.data, "assignment_id", required=False))
        if not _can_see_assignment(request.user, assignment):
            return Response({"success": False, "message": "Not allowed."},
                            status=status.HTTP_403_FORBIDDEN)
        today = timezone.localdate()
        records = {a.attendance_date: a for a in Attendance.objects.filter(assignment=assignment)}
        rows = []
        for day in _booking_days(assignment.care_request, until=today):
            rec = records.get(day)
            if rec:
                st = rec.status
            else:
                st = "NOT_MARKED" if day == today else "ABSENT"
            rows.append({
                "date": day,
                "status": st,
                "attendance_id": rec.id if rec else None,
                "check_in_time": timezone.localtime(rec.check_in).strftime("%H:%M")
                if rec and rec.check_in else None,
                "check_out_time": timezone.localtime(rec.check_out).strftime("%H:%M")
                if rec and rec.check_out else None,
                "working_hours": str(rec.working_hours) if rec else "0.00",
                "remarks": rec.remarks if rec else None,
            })
        cr = assignment.care_request
        return Response({
            "success": True,
            "assignment_id": assignment.id,
            "care_basis": cr.care_basis,
            "start_date": cr.preferred_date,
            "total_days": cr.duration_days,
            "summary": {
                "present": sum(r["status"] == "PRESENT" for r in rows),
                "half_day": sum(r["status"] == "HALF_DAY" for r in rows),
                "leave": sum(r["status"] == "LEAVE" for r in rows),
                "absent": sum(r["status"] == "ABSENT" for r in rows),
            },
            "data": rows,
        })

    post = get


class MarkAttendanceDayAPIView(APIView):
    """Caretaker admin: mark one day of a booking by hand
    {assignment_id, date YYYY-MM-DD, status PRESENT|ABSENT|HALF_DAY|LEAVE, remarks}."""
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if not is_admin(request.user):
            return Response({"success": False, "message": "Only Admin."},
                            status=status.HTTP_403_FORBIDDEN)
        from django.utils.dateparse import parse_date
        assignment = get_object_or_404(
            Assignment.objects.select_related("care_request"),
            id=read_id(request.data, "assignment_id"))
        if not _can_see_assignment(request.user, assignment):
            return Response({"success": False, "message": "Not your team's booking."},
                            status=status.HTTP_403_FORBIDDEN)
        day = parse_date(str(request.data.get("date") or ""))
        new_status = str(request.data.get("status") or "").upper()
        valid = [c[0] for c in Attendance.STATUS_CHOICES]
        if not day or new_status not in valid:
            return Response({"success": False,
                             "message": "date (YYYY-MM-DD) and a valid status are required.",
                             "valid_statuses": valid}, status=status.HTTP_400_BAD_REQUEST)
        if day > timezone.localdate() or day not in set(_booking_days(assignment.care_request)):
            return Response({"success": False,
                             "message": "Date is outside this booking or in the future."},
                            status=status.HTTP_400_BAD_REQUEST)
        rec, _ = Attendance.objects.update_or_create(
            caretaker_id=assignment.caretaker_id, assignment=assignment,
            attendance_date=day,
            defaults={"status": new_status,
                      "remarks": request.data.get("remarks") or f"Marked by {request.user.email}"})
        return Response({"success": True, "message": "Attendance saved.",
                         "data": AttendanceSerializer(rec, context={"request": request}).data})
