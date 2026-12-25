from datetime import date, datetime
from decimal import Decimal

from django.shortcuts import get_object_or_404
from django.db.models import Count, Avg, Sum, Q
from django.db.models.functions import Coalesce

from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework import status
from rest_framework.permissions import IsAuthenticated

from apps.accounts.models import User
from apps.assignments.models import Assignment
from apps.attendance.models import Attendance
from apps.ratings.models import Rating

from .models import CaretakerPerformance
from .serializers import CaretakerPerformanceSerializer


from apps.common.dates import kolkata_date_range
from apps.common.params import read_date, read_id
def is_admin(user):
    return user.role in ["SUPER_ADMIN", "CARETAKER_ADMIN"]


def team_scope(user, qs, field="caretaker_id"):
    """A caretaker admin sees only their own caretakers."""
    if user.role == "CARETAKER_ADMIN":
        from apps.caretakers.team import team_user_ids
        return qs.filter(**{f"{field}__in": team_user_ids(user)})
    return qs


# Weights of the performance score (out of 100).
WEIGHTS = {"completion": 40, "rating": 30, "acceptance": 15, "attendance": 15}


def calculate_score(assignments, attendance_records, average_rating):
    """Performance score 0-100 from four parts:

    completion  - completed jobs out of the jobs the caretaker took
                  (accepted + completed + cancelled)
    rating      - average customer rating out of 5
    acceptance  - jobs accepted out of jobs answered (accepted + rejected)
    attendance  - present days (half day = 0.5) out of marked days

    A part with no data yet (no ratings, no jobs ...) is left out and the
    other parts are scaled up, so a new caretaker is not marked Poor just
    because nobody rated them yet."""
    taken = assignments.filter(status__in=["ACCEPTED", "COMPLETED", "CANCELLED"]).count()
    completed = assignments.filter(status="COMPLETED").count()
    rejected = assignments.filter(status="REJECTED").count()
    marked = attendance_records.exclude(status="LEAVE").count()
    present = attendance_records.filter(status="PRESENT").count()
    half = attendance_records.filter(status="HALF_DAY").count()

    parts = {}
    if taken:
        parts["completion"] = completed / taken * 100
    if average_rating:
        parts["rating"] = float(average_rating) / 5 * 100
    if taken + rejected:
        parts["acceptance"] = taken / (taken + rejected) * 100
    if marked:
        parts["attendance"] = (present + half * 0.5) / marked * 100

    weight = sum(WEIGHTS[k] for k in parts)
    score = sum(parts[k] * WEIGHTS[k] for k in parts) / weight if weight else 0
    if score >= 90:
        status_ = "EXCELLENT"
    elif score >= 75:
        status_ = "GOOD"
    elif score >= 50:
        status_ = "AVERAGE"
    else:
        status_ = "POOR"
    return {"score": score, "status": status_,
            "parts": {k: round(v, 1) for k, v in parts.items()}}


# 1. Generate Performance Report - Admin
class GeneratePerformanceAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can generate performance report."
            }, status=status.HTTP_403_FORBIDDEN)

        caretaker_id = read_id(request.data, "caretaker_id")
        period_start = read_date(request.data, "period_start")
        period_end = read_date(request.data, "period_end")

        if not caretaker_id or not period_start or not period_end:
            return Response({
                "success": False,
                "message": "caretaker_id, period_start and period_end are required."
            }, status=status.HTTP_400_BAD_REQUEST)

        try:
            start = period_start.date() if isinstance(period_start, datetime) else period_start
            end = period_end.date() if isinstance(period_end, datetime) else period_end
        except (ValueError, TypeError):
            return Response({
                "success": False,
                "message": "Dates must be in YYYY-MM-DD format."
            }, status=status.HTTP_400_BAD_REQUEST)

        if start > end:
            return Response({
                "success": False,
                "message": "period_start cannot be after period_end."
            }, status=status.HTTP_400_BAD_REQUEST)

        caretaker = get_object_or_404(
            User,
            id=caretaker_id,
            role="CARETAKER"
        )
        from apps.caretakers.team import in_team
        if not in_team(request.user, caretaker.id):
            return Response({
                "success": False,
                "message": "This caretaker is not in your team."
            }, status=status.HTTP_403_FORBIDDEN)

        range_start, range_end = kolkata_date_range(start, end)
        assignments = Assignment.objects.filter(
            caretaker=caretaker,
            assigned_at__gte=range_start,
            assigned_at__lt=range_end,
        )

        total_assignments = assignments.count()
        completed_assignments = assignments.filter(
            status="COMPLETED"
        ).count()
        cancelled_assignments = assignments.filter(
            status="CANCELLED"
        ).count()

        attendance_records = Attendance.objects.filter(
            caretaker=caretaker,
            attendance_date__range=[start, end]
        )

        total_attendance_days = attendance_records.count()

        total_working_hours = attendance_records.aggregate(
            total=Coalesce(
                Sum("working_hours"),
                Decimal("0.00")
            )
        )["total"]

        ratings = Rating.objects.filter(
            caretaker=caretaker,
            is_active=True,
            is_approved=True,
            created_at__gte=range_start,
            created_at__lt=range_end,
        )

        rating_summary = ratings.aggregate(
            average=Avg("rating"),
            total=Count("id")
        )

        average_rating = rating_summary["average"] or Decimal("0")
        total_ratings = rating_summary["total"]

        perf = calculate_score(
            assignments, attendance_records,
            average_rating if total_ratings else None)
        performance_score = perf["score"]
        performance_status = perf["status"]

        report, created = CaretakerPerformance.objects.update_or_create(
            caretaker=caretaker,
            period_start=start,
            period_end=end,
            defaults={
                "total_assignments": total_assignments,
                "completed_assignments": completed_assignments,
                "cancelled_assignments": cancelled_assignments,
                "total_attendance_days": total_attendance_days,
                "total_working_hours": total_working_hours,
                "average_rating": average_rating,
                "total_ratings": total_ratings,
                "performance_score": round(
                    Decimal(str(performance_score)), 2
                ),
                "performance_status": performance_status,
                "generated_by": request.user,
                "is_active": True,
            }
        )

        return Response({
            "success": True,
            "message": (
                "Performance report generated successfully."
                if created else
                "Performance report regenerated successfully."
            ),
            "data": CaretakerPerformanceSerializer(report).data
        }, status=status.HTTP_201_CREATED if created else status.HTTP_200_OK)


# 2. My Performance - Caretaker
class MyPerformanceAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):

        if request.user.role != "CARETAKER":
            return Response({
                "success": False,
                "message": "Only Caretaker can view own performance."
            }, status=status.HTTP_403_FORBIDDEN)

        reports = CaretakerPerformance.objects.filter(
            caretaker=request.user,
            is_active=True
        )

        return Response({
            "success": True,
            "count": reports.count(),
            "data": CaretakerPerformanceSerializer(
                reports, many=True
            ).data
        })


# 3. All Performance Reports - Admin
class AllPerformanceAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can view all performance reports."
            }, status=status.HTTP_403_FORBIDDEN)

        reports = team_scope(request.user, CaretakerPerformance.objects.filter(is_active=True))

        return Response({
            "success": True,
            "count": reports.count(),
            "data": CaretakerPerformanceSerializer(
                reports, many=True
            ).data
        })


# 4. Performance Detail
class PerformanceDetailAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):

        report_id = read_id(request.query_params, "report_id")

        if not report_id:
            return Response({
                "success": False,
                "message": "report_id is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        report = get_object_or_404(
            team_scope(request.user, CaretakerPerformance.objects.all()),
            id=report_id,
            is_active=True
        )

        if (
            not is_admin(request.user)
            and report.caretaker_id != request.user.id
        ):
            return Response({
                "success": False,
                "message": "You do not have permission."
            }, status=status.HTTP_403_FORBIDDEN)

        return Response({
            "success": True,
            "data": CaretakerPerformanceSerializer(report).data
        })


# 5. Update Performance Remarks - Admin
class UpdatePerformanceAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can update performance remarks."
            }, status=status.HTTP_403_FORBIDDEN)

        report_id = read_id(request.data, "report_id")

        report = get_object_or_404(
            team_scope(request.user, CaretakerPerformance.objects.all()),
            id=report_id,
            is_active=True
        )

        for field in [
            "strengths",
            "improvement_areas",
            "admin_remarks"
        ]:
            if field in request.data:
                setattr(report, field, request.data[field])

        report.save()

        return Response({
            "success": True,
            "message": "Performance remarks updated successfully.",
            "data": CaretakerPerformanceSerializer(report).data
        })


# 6. Delete Performance Report - Admin (Soft Delete)
class DeletePerformanceAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can delete performance report."
            }, status=status.HTTP_403_FORBIDDEN)

        report_id = read_id(request.data, "report_id")

        report = get_object_or_404(
            team_scope(request.user, CaretakerPerformance.objects.all()),
            id=report_id,
            is_active=True
        )

        report.is_active = False
        report.save(update_fields=["is_active", "updated_at"])

        return Response({
            "success": True,
            "message": "Performance report deleted successfully."
        })


# 7. Filter Performance by Status - Admin
class FilterPerformanceByStatusAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can filter performance."
            }, status=status.HTTP_403_FORBIDDEN)

        performance_status = request.query_params.get("status")

        reports = team_scope(request.user, CaretakerPerformance.objects.filter(is_active=True))

        if performance_status:
            reports = reports.filter(
                performance_status=performance_status.upper()
            )

        return Response({
            "success": True,
            "count": reports.count(),
            "data": CaretakerPerformanceSerializer(
                reports, many=True
            ).data
        })


# 8. Filter Performance by Date - Admin
class FilterPerformanceByDateAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can filter performance."
            }, status=status.HTTP_403_FORBIDDEN)

        start_date = read_date(request.query_params, "start_date", required=False)
        end_date = read_date(request.query_params, "end_date", required=False)

        reports = team_scope(request.user, CaretakerPerformance.objects.filter(is_active=True))

        if start_date:
            reports = reports.filter(period_start__gte=start_date)

        if end_date:
            reports = reports.filter(period_end__lte=end_date)

        return Response({
            "success": True,
            "count": reports.count(),
            "data": CaretakerPerformanceSerializer(
                reports, many=True
            ).data
        })


# 9. Caretaker Performance - Admin
class CaretakerPerformanceAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can view caretaker performance."
            }, status=status.HTTP_403_FORBIDDEN)

        caretaker_id = read_id(request.query_params, "caretaker_id")

        if not caretaker_id:
            return Response({
                "success": False,
                "message": "caretaker_id is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        caretaker_qs = team_scope(
            request.user, User.objects.filter(role="CARETAKER"), field="id")
        caretaker = get_object_or_404(caretaker_qs, id=caretaker_id)

        reports = CaretakerPerformance.objects.filter(
            caretaker=caretaker,
            is_active=True
        )

        return Response({
            "success": True,
            "caretaker_id": caretaker.id,
            "caretaker_email": caretaker.email,
            "count": reports.count(),
            "data": CaretakerPerformanceSerializer(
                reports, many=True
            ).data
        })


# 10. Performance Dashboard Summary - Admin
class PerformanceDashboardAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can view performance dashboard."
            }, status=status.HTTP_403_FORBIDDEN)

        reports = team_scope(request.user, CaretakerPerformance.objects.filter(is_active=True))

        summary = reports.aggregate(
            total_reports=Count("id"),
            average_score=Avg("performance_score"),
            excellent_count=Count(
                "id",
                filter=Q(performance_status="EXCELLENT")
            ),
            good_count=Count(
                "id",
                filter=Q(performance_status="GOOD")
            ),
            average_count=Count(
                "id",
                filter=Q(performance_status="AVERAGE")
            ),
            poor_count=Count(
                "id",
                filter=Q(performance_status="POOR")
            )
        )

        return Response({
            "success": True,
            "data": summary
        })
