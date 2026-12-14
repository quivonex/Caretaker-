from django.apps import apps
from django.db.models import Count
from django.utils.dateparse import parse_date

from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework.permissions import IsAuthenticated
from rest_framework import status

from .models import Report
from .serializers import ReportSerializer


REPORT_MODELS = {
    "CUSTOMER": ("accounts", "User", "CUSTOMER"),
    "CARETAKER": ("accounts", "User", "CARETAKER"),
    "CARE_REQUEST": ("care_requests", "CareRequest", None),
    "ASSIGNMENT": ("assignments", "Assignment", None),
    "ATTENDANCE": ("attendance", "Attendance", None),
    "PAYMENT": ("payments", "Payment", None),
    "INVOICE": ("invoices", "Invoice", None),
    "SUBSCRIPTION": ("subscriptions", "CustomerSubscription", None),
    "COMPLAINT": ("complaints", "Complaint", None),
}


def is_admin(user):
    return user.role in ["SUPER_ADMIN", "CARETAKER_ADMIN"]


def get_report_data(report_type, date_from=None, date_to=None):

    report_types = (
        list(REPORT_MODELS.keys())
        if report_type == "ALL"
        else [report_type]
    )

    result = {}

    for key in report_types:

        app_label, model_name, role = REPORT_MODELS[key]

        try:
            model = apps.get_model(app_label, model_name)
        except LookupError:
            result[key] = {
                "error": f"{model_name} model not found."
            }
            continue

        queryset = model.objects.all()

        # Customer/Caretaker reports use User role.
        if role:
            queryset = queryset.filter(role=role)

        # Apply date filters only if the model has created_at.
        field_names = {
            field.name for field in model._meta.get_fields()
        }

        if "created_at" in field_names:
            if date_from:
                queryset = queryset.filter(
                    created_at__date__gte=date_from
                )

            if date_to:
                queryset = queryset.filter(
                    created_at__date__lte=date_to
                )

        total = queryset.count()

        item = {
            "total_records": total
        }

        if "is_active" in field_names:
            item["active_records"] = queryset.filter(
                is_active=True
            ).count()

            item["inactive_records"] = queryset.filter(
                is_active=False
            ).count()

        if "status" in field_names:
            item["status_wise_count"] = {
                row["status"]: row["total"]
                for row in queryset.values("status").annotate(
                    total=Count("id")
                )
            }

        result[key] = item

    return result


def validate_dates(data):

    date_from = data.get("date_from")
    date_to = data.get("date_to")

    if date_from:
        date_from = parse_date(str(date_from))

        if not date_from:
            return None, None, "Invalid date_from. Use YYYY-MM-DD."

    if date_to:
        date_to = parse_date(str(date_to))

        if not date_to:
            return None, None, "Invalid date_to. Use YYYY-MM-DD."

    if date_from and date_to and date_from > date_to:
        return None, None, "date_from cannot be after date_to."

    return date_from, date_to, None


# 1. Generate Report
class GenerateReportAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can generate reports."
            }, status=status.HTTP_403_FORBIDDEN)

        report_type = request.data.get("report_type")
        title = request.data.get("title")

        valid_types = [choice[0] for choice in Report.REPORT_TYPES]

        if report_type not in valid_types:
            return Response({
                "success": False,
                "message": "Invalid report_type.",
                "valid_types": valid_types
            }, status=status.HTTP_400_BAD_REQUEST)

        if not title:
            return Response({
                "success": False,
                "message": "title is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        date_from, date_to, error = validate_dates(request.data)

        if error:
            return Response({
                "success": False,
                "message": error
            }, status=status.HTTP_400_BAD_REQUEST)

        report_data = get_report_data(
            report_type,
            date_from,
            date_to
        )

        report = Report.objects.create(
            title=title,
            report_type=report_type,
            date_from=date_from,
            date_to=date_to,
            description=request.data.get("description", ""),
            report_data=report_data,
            generated_by=request.user
        )

        return Response({
            "success": True,
            "message": "Report generated successfully.",
            "data": ReportSerializer(report).data
        }, status=status.HTTP_201_CREATED)


# 2. All Reports - Admin
class AllReportsAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can view all reports."
            }, status=status.HTTP_403_FORBIDDEN)

        reports = Report.objects.filter(is_active=True)

        return Response({
            "success": True,
            "count": reports.count(),
            "data": ReportSerializer(reports, many=True).data
        })


# 3. My Generated Reports
class MyReportsAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can view generated reports."
            }, status=status.HTTP_403_FORBIDDEN)

        reports = Report.objects.filter(
            generated_by=request.user,
            is_active=True
        )

        return Response({
            "success": True,
            "count": reports.count(),
            "data": ReportSerializer(reports, many=True).data
        })


# 4. Report Detail
class ReportDetailAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can view report details."
            }, status=status.HTTP_403_FORBIDDEN)

        report_id = request.data.get("report_id")

        try:
            report = Report.objects.get(
                id=report_id,
                is_active=True
            )
        except Report.DoesNotExist:
            return Response({
                "success": False,
                "message": "Report not found."
            }, status=status.HTTP_404_NOT_FOUND)

        return Response({
            "success": True,
            "data": ReportSerializer(report).data
        })


# 5. Update Report
class UpdateReportAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can update reports."
            }, status=status.HTTP_403_FORBIDDEN)

        report_id = request.data.get("report_id")

        try:
            report = Report.objects.get(
                id=report_id,
                is_active=True
            )
        except Report.DoesNotExist:
            return Response({
                "success": False,
                "message": "Report not found."
            }, status=status.HTTP_404_NOT_FOUND)

        if "title" in request.data:
            report.title = request.data.get("title")

        if "description" in request.data:
            report.description = request.data.get("description")

        report.save()

        return Response({
            "success": True,
            "message": "Report updated successfully.",
            "data": ReportSerializer(report).data
        })


# 6. Delete Report - Soft Delete
class DeleteReportAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can delete reports."
            }, status=status.HTTP_403_FORBIDDEN)

        report_id = request.data.get("report_id")

        try:
            report = Report.objects.get(
                id=report_id,
                is_active=True
            )
        except Report.DoesNotExist:
            return Response({
                "success": False,
                "message": "Report not found."
            }, status=status.HTTP_404_NOT_FOUND)

        report.is_active = False
        report.save()

        return Response({
            "success": True,
            "message": "Report deleted successfully."
        })


# 7. Filter Reports By Type
class FilterReportsByTypeAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can filter reports."
            }, status=status.HTTP_403_FORBIDDEN)

        report_type = request.data.get("report_type")

        if report_type not in dict(Report.REPORT_TYPES):
            return Response({
                "success": False,
                "message": "Invalid report_type."
            }, status=status.HTTP_400_BAD_REQUEST)

        reports = Report.objects.filter(
            report_type=report_type,
            is_active=True
        )

        return Response({
            "success": True,
            "count": reports.count(),
            "data": ReportSerializer(reports, many=True).data
        })


# 8. Filter Reports By Date
class FilterReportsByDateAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can filter reports."
            }, status=status.HTTP_403_FORBIDDEN)

        date_from, date_to, error = validate_dates(request.data)

        if error:
            return Response({
                "success": False,
                "message": error
            }, status=status.HTTP_400_BAD_REQUEST)

        reports = Report.objects.filter(is_active=True)

        if date_from:
            reports = reports.filter(created_at__date__gte=date_from)

        if date_to:
            reports = reports.filter(created_at__date__lte=date_to)

        return Response({
            "success": True,
            "count": reports.count(),
            "data": ReportSerializer(reports, many=True).data
        })


# 9. Reports Dashboard
class ReportsDashboardAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can view reports dashboard."
            }, status=status.HTTP_403_FORBIDDEN)

        reports = Report.objects.filter(is_active=True)

        type_counts = {
            row["report_type"]: row["total"]
            for row in reports.values("report_type").annotate(
                total=Count("id")
            )
        }

        return Response({
            "success": True,
            "data": {
                "total_reports": reports.count(),
                "my_reports": reports.filter(
                    generated_by=request.user
                ).count(),
                "report_type_wise_count": type_counts
            }
        })


# 10. Regenerate Report
class RegenerateReportAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can regenerate reports."
            }, status=status.HTTP_403_FORBIDDEN)

        report_id = request.data.get("report_id")

        try:
            report = Report.objects.get(
                id=report_id,
                is_active=True
            )
        except Report.DoesNotExist:
            return Response({
                "success": False,
                "message": "Report not found."
            }, status=status.HTTP_404_NOT_FOUND)

        report.report_data = get_report_data(
            report.report_type,
            report.date_from,
            report.date_to
        )

        report.generated_by = request.user
        report.save()

        return Response({
            "success": True,
            "message": "Report regenerated successfully.",
            "data": ReportSerializer(report).data
        })