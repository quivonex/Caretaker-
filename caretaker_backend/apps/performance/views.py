from datetime import date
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


def is_admin(user):
    return user.role in ["SUPER_ADMIN", "CARETAKER_ADMIN"]


# 1. Generate Performance Report - Admin
class GeneratePerformanceAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can generate performance report."
            }, status=status.HTTP_403_FORBIDDEN)

        caretaker_id = request.data.get("caretaker_id")
        period_start = request.data.get("period_start")
        period_end = request.data.get("period_end")

        if not caretaker_id or not period_start or not period_end:
            return Response({
                "success": False,
                "message": "caretaker_id, period_start and period_end are required."
            }, status=status.HTTP_400_BAD_REQUEST)

        try:
            start = date.fromisoformat(period_start)
            end = date.fromisoformat(period_end)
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

        assignments = Assignment.objects.filter(
            caretaker=caretaker,
            assigned_at__date__range=[start, end]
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
            created_at__date__range=[start, end]
        )

        rating_summary = ratings.aggregate(
            average=Avg("rating"),
            total=Count("id")
        )

        average_rating = rating_summary["average"] or Decimal("0")
        total_ratings = rating_summary["total"]

        completion_percentage = (
            completed_assignments / total_assignments * 100
            if total_assignments else 0
        )

        rating_score = float(average_rating) / 5 * 100

        performance_score = (
            completion_percentage * 0.60 +
            rating_score * 0.40
        )

        if performance_score >= 90:
            performance_status = "EXCELLENT"
        elif performance_score >= 75:
            performance_status = "GOOD"
        elif performance_score >= 50:
            performance_status = "AVERAGE"
        else:
            performance_status = "POOR"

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

        reports = CaretakerPerformance.objects.filter(is_active=True)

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

        report_id = request.query_params.get("report_id")

        if not report_id:
            return Response({
                "success": False,
                "message": "report_id is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        report = get_object_or_404(
            CaretakerPerformance,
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

        report_id = request.data.get("report_id")

        report = get_object_or_404(
            CaretakerPerformance,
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

        report_id = request.data.get("report_id")

        report = get_object_or_404(
            CaretakerPerformance,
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

        reports = CaretakerPerformance.objects.filter(is_active=True)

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

        start_date = request.query_params.get("start_date")
        end_date = request.query_params.get("end_date")

        reports = CaretakerPerformance.objects.filter(is_active=True)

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

        caretaker_id = request.query_params.get("caretaker_id")

        if not caretaker_id:
            return Response({
                "success": False,
                "message": "caretaker_id is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        caretaker = get_object_or_404(
            User,
            id=caretaker_id,
            role="CARETAKER"
        )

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

        reports = CaretakerPerformance.objects.filter(is_active=True)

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