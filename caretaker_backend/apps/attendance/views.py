
from decimal import Decimal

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


def is_admin(user):
    return user.role in ["SUPER_ADMIN", "CARETAKER_ADMIN"]


# 1. CARETAKER CHECK-IN API
class CheckInAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if request.user.role != "CARETAKER":
            return Response({
                "success": False,
                "message": "Only Caretaker can check-in."
            }, status=status.HTTP_403_FORBIDDEN)

        assignment_id = request.data.get("assignment")

        assignment = None

        if assignment_id:
            assignment = get_object_or_404(
                Assignment,
                id=assignment_id,
                caretaker=request.user
            )

            if assignment.status != "ACCEPTED":
                return Response({
                    "success": False,
                    "message": "You must accept the assignment before check-in."
                }, status=status.HTTP_400_BAD_REQUEST)

        try:
            lat, lng, accuracy, place = read_location(request.data, "check_in")
            photo = read_photo(request.FILES, "check_in_photo")
        except LocationError as exc:
            return Response({
                "success": False,
                "message": str(exc)
            }, status=status.HTTP_400_BAD_REQUEST)

        today = timezone.localdate()

        existing = Attendance.objects.filter(
            caretaker=request.user,
            attendance_date=today,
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
            attendance_date=today,
            check_in=timezone.now(),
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

        attendance_id = request.data.get("attendance_id")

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
        attendance.working_hours = Decimal(
            str(round(duration.total_seconds() / 3600, 2))
        )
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

        queryset = Attendance.objects.select_related(
            "caretaker", "assignment"
        ).all()

        return Response({
            "success": True,
            "message": "All attendance fetched successfully.",
            "data": AttendanceSerializer(queryset, many=True).data
        }, status=status.HTTP_200_OK)


# 5. ATTENDANCE DETAIL API
class AttendanceDetailAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        attendance_id = request.data.get("attendance_id")

        if not attendance_id:
            return Response({
                "success": False,
                "message": "attendance_id is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        queryset = Attendance.objects.all()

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

        attendance_id = request.data.get("attendance_id")

        if not attendance_id:
            return Response({
                "success": False,
                "message": "attendance_id is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        attendance = get_object_or_404(
            Attendance,
            id=attendance_id
        )

        serializer = AttendanceSerializer(
            attendance,
            data=request.data,
            partial=True
        )

        if serializer.is_valid():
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

        attendance_id = request.data.get("attendance_id")

        if not attendance_id:
            return Response({
                "success": False,
                "message": "attendance_id is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        attendance = get_object_or_404(
            Attendance,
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

        queryset = Attendance.objects.filter(
            attendance_date=attendance_date
        )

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

        queryset = Attendance.objects.filter(
            attendance_date__year=year,
            attendance_date__month=month
        )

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

        caretaker_id = request.data.get("caretaker_id")

        if not caretaker_id:
            return Response({
                "success": False,
                "message": "caretaker_id is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        queryset = Attendance.objects.filter(
            caretaker_id=caretaker_id,
            caretaker__role="CARETAKER"
        )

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
        qs = Attendance.objects.select_related(
            "caretaker", "assignment__care_request__patient",
            "assignment__care_request__service")
        if request.user.role == "CARETAKER_ADMIN":
            qs = qs.filter(caretaker_id__in=team_user_ids(request.user))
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
