from django.shortcuts import get_object_or_404
from django.utils import timezone
from django.db import transaction
from django.db.models import Q
from decimal import Decimal

from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework.permissions import IsAuthenticated
from rest_framework import status

from apps.assignments.models import Assignment
from apps.attendance.models import Attendance
from apps.care_requests.models import CareRequest
from apps.care_requests.scheduling import job_last_day

from .models import ServiceTracking
from .serializers import ServiceTrackingSerializer


from apps.common.params import read_id
def is_admin(user):
    return user.role in ["SUPER_ADMIN", "CARETAKER_ADMIN"]


def own_tracking(user, queryset):
    """Caretaker admins see tracking only for assignments they own."""
    if user.role != "CARETAKER_ADMIN":
        return queryset
    from apps.caretakers.team import own_assignments
    return queryset.filter(
        assignment__in=own_assignments(user, Assignment.objects.all())
    )


# 1. START SERVICE - CARETAKER
class StartServiceAPIView(APIView):
    permission_classes = [IsAuthenticated]

    # Caretaker Mobile App
    def post(self, request):

        if request.user.role != "CARETAKER":
            return Response({
                "success": False,
                "message": "Only Caretaker can start service."
            }, status=status.HTTP_403_FORBIDDEN)

        assignment_id = read_id(request.data, "assignment_id")

        if not assignment_id:
            return Response({
                "success": False,
                "message": "assignment_id is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        with transaction.atomic():

            assignment = get_object_or_404(
                Assignment.objects.select_for_update(),
                id=assignment_id,
                caretaker=request.user,
                is_active=True
            )

            if assignment.status != "ACCEPTED":
                return Response({
                    "success": False,
                    "message": "Assignment must be accepted before starting service."
                }, status=status.HTTP_400_BAD_REQUEST)

            today = timezone.localdate()
            existing = ServiceTracking.objects.filter(
                assignment=assignment,
                service_date=today
            ).first()
            if existing:
                return Response({
                    "success": False,
                    "message": "Service tracking already exists for today.",
                    "data": ServiceTrackingSerializer(existing).data
                }, status=status.HTTP_400_BAD_REQUEST)

            attendance = Attendance.objects.filter(
                caretaker=request.user,
                assignment=assignment,
                check_in__isnull=False,
                check_out__isnull=True
            ).order_by("-attendance_date").first()
            if not attendance:
                return Response({
                    "success": False,
                    "message": "Please check-in before starting service."
                }, status=status.HTTP_400_BAD_REQUEST)
            today = attendance.attendance_date

            # An earlier day that was not completed has to be closed first.
            running = ServiceTracking.objects.filter(
                assignment=assignment,
                status="IN_PROGRESS"
            ).exclude(service_date=today).first()

            if running:
                return Response({
                    "success": False,
                    "message": "Please complete the service of "
                               f"{running.service_date.strftime('%d %b %Y')} first.",
                    "data": ServiceTrackingSerializer(running).data
                }, status=status.HTTP_400_BAD_REQUEST)

            existing = ServiceTracking.objects.filter(
                assignment=assignment,
                service_date=today
            ).first()

            if existing:
                return Response({
                    "success": False,
                    "message": "Service tracking already exists for today.",
                    "data": ServiceTrackingSerializer(existing).data
                }, status=status.HTTP_400_BAD_REQUEST)

            tracking = ServiceTracking.objects.create(
                assignment=assignment,
                caretaker=request.user,
                service_date=today,
                status="IN_PROGRESS",
                started_at=timezone.now(),
                start_location=request.data.get("start_location"),
                notes=request.data.get("notes")
            )

        return Response({
            "success": True,
            "message": "Service started successfully.",
            "data": ServiceTrackingSerializer(tracking).data
        }, status=status.HTTP_201_CREATED)
        
        
# 2. MY SERVICE TRACKING - CARETAKER
class MyServiceTrackingAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if request.user.role != "CARETAKER":
            return Response({
                "success": False,
                "message": "Only Caretaker can view own service tracking."
            }, status=status.HTTP_403_FORBIDDEN)

        queryset = ServiceTracking.objects.filter(
            caretaker=request.user
        )

        return Response({
            "success": True,
            "message": "My service tracking fetched successfully.",
            "data": ServiceTrackingSerializer(queryset, many=True).data
        }, status=status.HTTP_200_OK)


# 3. ALL SERVICE TRACKING - ADMIN
class AllServiceTrackingAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can view all service tracking."
            }, status=status.HTTP_403_FORBIDDEN)

        queryset = own_tracking(request.user, ServiceTracking.objects.select_related(
            "caretaker", "assignment"
        ).all())

        return Response({
            "success": True,
            "message": "All service tracking fetched successfully.",
            "data": ServiceTrackingSerializer(queryset, many=True).data
        }, status=status.HTTP_200_OK)


# 4. SERVICE DETAIL
class ServiceTrackingDetailAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        tracking_id = read_id(request.data, "tracking_id")

        if not tracking_id:
            return Response({
                "success": False,
                "message": "tracking_id is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        queryset = own_tracking(request.user, ServiceTracking.objects.all())

        if request.user.role == "CARETAKER":
            queryset = queryset.filter(caretaker=request.user)
        elif not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Permission denied."
            }, status=status.HTTP_403_FORBIDDEN)

        tracking = get_object_or_404(queryset, id=tracking_id)

        return Response({
            "success": True,
            "message": "Service tracking detail fetched successfully.",
            "data": ServiceTrackingSerializer(tracking).data
        }, status=status.HTTP_200_OK)


# 5. UPDATE SERVICE - ADMIN
class UpdateServiceTrackingAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can update service tracking."
            }, status=status.HTTP_403_FORBIDDEN)

        tracking_id = read_id(request.data, "tracking_id")

        if not tracking_id:
            return Response({
                "success": False,
                "message": "tracking_id is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        tracking = get_object_or_404(
            own_tracking(request.user, ServiceTracking.objects.all()),
            id=tracking_id
        )

        serializer = ServiceTrackingSerializer(
            tracking,
            data=request.data,
            partial=True
        )

        if serializer.is_valid():
            service_date = serializer.validated_data.get("service_date")
            if service_date and ServiceTracking.objects.filter(
                assignment_id=tracking.assignment_id,
                service_date=service_date
            ).exclude(id=tracking.id).exists():
                return Response({
                    "success": False,
                    "message": "This job already has service tracking for this date."
                }, status=status.HTTP_400_BAD_REQUEST)

            serializer.save()

            return Response({
                "success": True,
                "message": "Service tracking updated successfully.",
                "data": serializer.data
            }, status=status.HTTP_200_OK)

        return Response({
            "success": False,
            "errors": serializer.errors
        }, status=status.HTTP_400_BAD_REQUEST)


# 6. COMPLETE SERVICE - CARETAKER
class CompleteServiceAPIView(APIView):
    permission_classes = [IsAuthenticated]

    # Caretaker Mobile App
    def post(self, request):

        if request.user.role != "CARETAKER":
            return Response({
                "success": False,
                "message": "Only Caretaker can complete service."
            }, status=status.HTTP_403_FORBIDDEN)

        tracking_id = read_id(request.data, "tracking_id")

        if not tracking_id:
            return Response({
                "success": False,
                "message": "tracking_id is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        with transaction.atomic():

            tracking = get_object_or_404(
                ServiceTracking.objects.select_for_update(),
                id=tracking_id,
                caretaker=request.user
            )

            if tracking.status != "IN_PROGRESS":
                return Response({
                    "success": False,
                    "message": "Only in-progress service can be completed."
                }, status=status.HTTP_400_BAD_REQUEST)

            if not tracking.started_at:
                return Response({
                    "success": False,
                    "message": "Service start time is missing."
                }, status=status.HTTP_400_BAD_REQUEST)

            assignment = Assignment.objects.select_for_update().filter(
                id=tracking.assignment_id,
                caretaker=request.user
            ).first()

            if not assignment or assignment.status != "ACCEPTED":
                return Response({
                    "success": False,
                    "message": "Valid accepted assignment not found."
                }, status=status.HTTP_400_BAD_REQUEST)

            care_request = CareRequest.objects.select_for_update().filter(
                id=assignment.care_request_id
            ).first()

            if not care_request:
                return Response({
                    "success": False,
                    "message": "Related care request not found."
                }, status=status.HTTP_404_NOT_FOUND)

            attendance = Attendance.objects.select_for_update().filter(
                assignment=assignment,
                caretaker=request.user,
                attendance_date=tracking.service_date,
                check_in__isnull=False
            ).first()

            if not attendance:
                return Response({
                    "success": False,
                    "message": "Attendance record not found."
                }, status=status.HTTP_400_BAD_REQUEST)

            if attendance.check_out:
                return Response({
                    "success": False,
                    "message": "Attendance is already checked-out."
                }, status=status.HTTP_400_BAD_REQUEST)

            end_time = timezone.now()

            duration_seconds = (
                end_time - tracking.started_at
            ).total_seconds()

            tracking.ended_at = end_time
            tracking.duration_minutes = max(
                0, int(duration_seconds / 60)
            )
            tracking.status = "COMPLETED"
            tracking.end_location = request.data.get("end_location")

            if request.data.get("notes"):
                tracking.notes = request.data.get("notes")

            tracking.save()

            # Automatic Attendance Check-Out
            attendance.check_out = end_time
            attendance.check_out_location = request.data.get(
                "end_location"
            )

            attendance_duration = (
                end_time - attendance.check_in
            ).total_seconds()

            attendance.working_hours = Decimal(
                str(round(attendance_duration / 3600, 2))
            )

            attendance.save()

            # The job is completed (and the payout created) only on the
            # last day of the booking; before that only today is closed.
            last_day = job_last_day(care_request)
            job_completed = tracking.service_date >= last_day

            if job_completed:
                # Automatic Assignment Completion
                assignment.status = "COMPLETED"
                assignment.save(update_fields=["status", "updated_at"])

                # Automatic Care Request Completion
                care_request.status = "COMPLETED"
                care_request.save(update_fields=["status", "updated_at"])

        return Response({
            "success": True,
            "message": (
                "Service completed successfully. Attendance checked-out, Assignment and Care Request completed."
                if job_completed else
                "Service for today completed. Attendance checked-out. "
                f"The job continues until {last_day.strftime('%d %b %Y')}."),
            "data": {
                "job_completed": job_completed,
                "tracking": ServiceTrackingSerializer(tracking).data,
                "assignment_status": assignment.status,
                "care_request_status": care_request.status,
                "attendance_id": attendance.id,
                "attendance_check_out": attendance.check_out,
                "working_hours": attendance.working_hours
            }
        }, status=status.HTTP_200_OK)


# 7. CANCEL SERVICE - ADMIN
class CancelServiceTrackingAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can cancel service tracking."
            }, status=status.HTTP_403_FORBIDDEN)

        tracking_id = read_id(request.data, "tracking_id")

        if not tracking_id:
            return Response({
                "success": False,
                "message": "tracking_id is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        tracking = get_object_or_404(
            own_tracking(request.user, ServiceTracking.objects.all()),
            id=tracking_id
        )

        if tracking.status != "IN_PROGRESS":
            return Response({
                "success": False,
                "message": "Only in-progress service can be cancelled."
            }, status=status.HTTP_400_BAD_REQUEST)

        tracking.status = "CANCELLED"
        tracking.ended_at = timezone.now()
        tracking.duration_minutes = max(
            0,
            int((tracking.ended_at - tracking.started_at).total_seconds() / 60)
        )
        tracking.notes = request.data.get("notes", tracking.notes)
        tracking.save()

        return Response({
            "success": True,
            "message": "Service cancelled successfully.",
            "data": ServiceTrackingSerializer(tracking).data
        }, status=status.HTTP_200_OK)


# 8. FILTER BY STATUS - ADMIN
class FilterServiceTrackingByStatusAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can filter service tracking."
            }, status=status.HTTP_403_FORBIDDEN)

        tracking_status = request.data.get("status")

        if not tracking_status:
            return Response({
                "success": False,
                "message": "status is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        valid_statuses = [
            choice[0] for choice in ServiceTracking.STATUS_CHOICES
        ]

        if tracking_status not in valid_statuses:
            return Response({
                "success": False,
                "message": "Invalid status.",
                "valid_statuses": valid_statuses
            }, status=status.HTTP_400_BAD_REQUEST)

        queryset = own_tracking(request.user, ServiceTracking.objects.filter(
            status=tracking_status
        ))

        return Response({
            "success": True,
            "message": "Service tracking filtered successfully.",
            "data": ServiceTrackingSerializer(queryset, many=True).data
        }, status=status.HTTP_200_OK)


# 9. FILTER BY DATE - ADMIN
class FilterServiceTrackingByDateAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can filter service tracking."
            }, status=status.HTTP_403_FORBIDDEN)

        service_date = request.data.get("service_date")

        if not service_date:
            return Response({
                "success": False,
                "message": "service_date is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        queryset = own_tracking(request.user, ServiceTracking.objects.filter(
            service_date=service_date
        ))

        return Response({
            "success": True,
            "message": "Service tracking filtered by date.",
            "data": ServiceTrackingSerializer(queryset, many=True).data
        }, status=status.HTTP_200_OK)


# 10. DELETE SERVICE TRACKING - ADMIN
class DeleteServiceTrackingAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can delete service tracking."
            }, status=status.HTTP_403_FORBIDDEN)

        tracking_id = read_id(request.data, "tracking_id")

        if not tracking_id:
            return Response({
                "success": False,
                "message": "tracking_id is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        tracking = get_object_or_404(
            own_tracking(request.user, ServiceTracking.objects.all()),
            id=tracking_id
        )

        tracking.delete()

        return Response({
            "success": True,
            "message": "Service tracking deleted successfully."
        }, status=status.HTTP_200_OK)
