from django.db.models import Q
from django.shortcuts import get_object_or_404
from django.utils import timezone

from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework import status
from rest_framework.permissions import IsAuthenticated

from apps.accounts.models import User
from apps.assignments.models import Assignment

from .models import Complaint
from .serializers import ComplaintSerializer


from apps.common.params import read_id, read_text
def is_admin(user):
    return user.role in ["SUPER_ADMIN", "CARETAKER_ADMIN"]


def own_complaints(user, queryset):
    """Caretaker admins see complaints linked to their team or work."""
    if user.role != "CARETAKER_ADMIN":
        return queryset
    from apps.caretakers.team import team_user_ids
    team = team_user_ids(user)
    return queryset.filter(
        Q(caretaker_id__in=team)
        | Q(assignment__caretaker_id__in=team)
        | Q(assignment__care_request__handled_by=user)
        | Q(equipment_request__item__owner=user)
        | Q(raised_by_id__in=team)
        | Q(assigned_to=user)
    ).distinct()


# 1. Create Complaint - Customer
class CreateComplaintAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        if request.user.role == "CARETAKER":
            return _create_caretaker_complaint(request)

        if request.user.role != "CUSTOMER":
            return Response({
                "success": False,
                "message": "Only Customer or Caretaker can create complaint."
            }, status=status.HTTP_403_FORBIDDEN)

        subject = read_text(request.data, "subject", max_length=200)
        description = read_text(request.data, "description")

        if not subject or not description:
            return Response({
                "success": False,
                "message": "subject and description are required."
            }, status=status.HTTP_400_BAD_REQUEST)

        assignment = None
        caretaker = None

        assignment_id = read_id(request.data, "assignment_id")

        if assignment_id:
            assignment = get_object_or_404(
                Assignment,
                id=assignment_id
            )

            if assignment.care_request.customer_id != request.user.id:
                return Response({
                    "success": False,
                    "message": "You cannot complain about another customer's assignment."
                }, status=status.HTTP_403_FORBIDDEN)

            caretaker = assignment.caretaker

        equipment_request = None
        equipment_request_id = read_id(request.data, "equipment_request_id")
        if equipment_request_id:
            from apps.equipment.models import EquipmentRequest
            equipment_request = get_object_or_404(
                EquipmentRequest,
                id=equipment_request_id,
                customer=request.user
            )

        category = read_text(request.data, "category", required=False,
                             max_length=30) or "OTHER"
        category = category.upper()
        if equipment_request and category == "OTHER":
            category = "EQUIPMENT"
        priority = read_text(request.data, "priority", required=False,
                             max_length=20) or "MEDIUM"
        priority = priority.upper()

        valid_categories = [
            "SERVICE_QUALITY", "CARETAKER_BEHAVIOUR",
            "LATE_SERVICE", "PAYMENT", "SAFETY", "EQUIPMENT", "OTHER"
        ]

        valid_priorities = ["LOW", "MEDIUM", "HIGH", "URGENT"]

        if category not in valid_categories or priority not in valid_priorities:
            return Response({
                "success": False,
                "message": "Invalid category or priority."
            }, status=status.HTTP_400_BAD_REQUEST)

        complaint = Complaint.objects.create(
            customer=request.user,
            assignment=assignment,
            caretaker=caretaker,
            equipment_request=equipment_request,
            raised_by=request.user,
            category=category,
            subject=subject,
            description=description,
            priority=priority
        )

        return Response({
            "success": True,
            "message": "Complaint submitted successfully.",
            "data": ComplaintSerializer(complaint).data
        }, status=status.HTTP_201_CREATED)



CARETAKER_CATEGORIES = [
    "CUSTOMER_BEHAVIOUR", "WORKPLACE_SAFETY", "SALARY", "PAYMENT",
    "EQUIPMENT", "SAFETY", "OTHER",
]


def _create_caretaker_complaint(request):
    """Caretaker complaint: optionally about one of own assignments."""
    subject = request.data.get("subject")
    description = request.data.get("description")
    if not subject or not description:
        return Response({
            "success": False,
            "message": "subject and description are required."
        }, status=status.HTTP_400_BAD_REQUEST)

    assignment = None
    customer = None
    if read_id(request.data, "assignment_id", required=False):
        assignment = get_object_or_404(
            Assignment,
            id=read_id(request.data, "assignment_id"),
            caretaker=request.user
        )
        customer = assignment.care_request.customer

    category = str(read_id(request.data, "category") or "OTHER").upper()
    priority = str(request.data.get("priority") or "MEDIUM").upper()
    if category not in CARETAKER_CATEGORIES or priority not in [
        "LOW", "MEDIUM", "HIGH", "URGENT"
    ]:
        return Response({
            "success": False,
            "message": "Invalid category or priority.",
            "valid_categories": CARETAKER_CATEGORIES
        }, status=status.HTTP_400_BAD_REQUEST)

    complaint = Complaint.objects.create(
        customer=customer,
        caretaker=request.user,
        raised_by=request.user,
        assignment=assignment,
        category=category,
        subject=subject,
        description=description,
        priority=priority
    )
    return Response({
        "success": True,
        "message": "Complaint submitted successfully.",
        "data": ComplaintSerializer(complaint).data
    }, status=status.HTTP_201_CREATED)


# 2. My Complaints - Customer
class MyComplaintsAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):

        if request.user.role == "CARETAKER":
            complaints = Complaint.objects.filter(
                raised_by=request.user,
                is_active=True
            )
        elif request.user.role == "CUSTOMER":
            complaints = Complaint.objects.filter(
                customer=request.user,
                is_active=True
            ).filter(
                Q(raised_by__isnull=True) | Q(raised_by=request.user)
            )
        else:
            return Response({
                "success": False,
                "message": "Only Customer or Caretaker can view own complaints."
            }, status=status.HTTP_403_FORBIDDEN)

        return Response({
            "success": True,
            "count": complaints.count(),
            "data": ComplaintSerializer(complaints, many=True).data
        })


# 3. All Complaints - Admin
class AllComplaintsAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can view all complaints."
            }, status=status.HTTP_403_FORBIDDEN)

        complaints = own_complaints(
            request.user,
            Complaint.objects.filter(is_active=True).select_related(
                "customer", "caretaker", "raised_by"))

        source = str(request.query_params.get("source", "")).upper()
        if source == "CARETAKER":
            complaints = complaints.filter(raised_by__role="CARETAKER")
        elif source == "CUSTOMER":
            complaints = complaints.exclude(raised_by__role="CARETAKER")

        return Response({
            "success": True,
            "count": complaints.count(),
            "data": ComplaintSerializer(complaints, many=True).data
        })


# 4. Complaint Detail
class ComplaintDetailAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):

        complaint_id = read_id(request.query_params, "complaint_id")

        if not complaint_id:
            return Response({
                "success": False,
                "message": "complaint_id is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        complaint = get_object_or_404(
            own_complaints(request.user, Complaint.objects.all()),
            id=complaint_id,
            is_active=True
        )

        allowed = (
            is_admin(request.user)
            or complaint.customer_id == request.user.id
            or complaint.caretaker_id == request.user.id
            or complaint.raised_by_id == request.user.id
        )

        if not allowed:
            return Response({
                "success": False,
                "message": "You do not have permission."
            }, status=status.HTTP_403_FORBIDDEN)

        return Response({
            "success": True,
            "data": ComplaintSerializer(complaint).data
        })


# 5. Assign Complaint - Admin
class AssignComplaintAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can assign complaint."
            }, status=status.HTTP_403_FORBIDDEN)

        complaint_id = read_id(request.data, "complaint_id")
        admin_id = request.data.get("assigned_to")

        if not complaint_id or not admin_id:
            return Response({
                "success": False,
                "message": "complaint_id and assigned_to are required."
            }, status=status.HTTP_400_BAD_REQUEST)

        complaint = get_object_or_404(
            own_complaints(request.user, Complaint.objects.all()),
            id=complaint_id,
            is_active=True
        )

        assigned_admin = get_object_or_404(
            User,
            id=admin_id,
            role__in=["SUPER_ADMIN", "CARETAKER_ADMIN"]
        )

        complaint.assigned_to = assigned_admin
        complaint.status = "ASSIGNED"
        complaint.save()

        return Response({
            "success": True,
            "message": "Complaint assigned successfully.",
            "data": ComplaintSerializer(complaint).data
        })


# 6. Update Complaint Status - Admin
class UpdateComplaintStatusAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can update complaint status."
            }, status=status.HTTP_403_FORBIDDEN)

        complaint_id = read_id(request.data, "complaint_id")
        new_status = request.data.get("status", "").upper()

        complaint = get_object_or_404(
            own_complaints(request.user, Complaint.objects.all()),
            id=complaint_id,
            is_active=True
        )

        valid_statuses = [
            "OPEN", "ASSIGNED", "IN_PROGRESS",
            "RESOLVED", "REJECTED", "CLOSED"
        ]

        if new_status not in valid_statuses:
            return Response({
                "success": False,
                "message": "Invalid complaint status."
            }, status=status.HTTP_400_BAD_REQUEST)

        complaint.status = new_status

        if new_status == "RESOLVED":
            complaint.resolved_at = timezone.now()
            complaint.resolution_notes = request.data.get(
                "resolution_notes", ""
            )

        elif new_status == "CLOSED":
            complaint.closed_at = timezone.now()

        complaint.save()

        return Response({
            "success": True,
            "message": "Complaint status updated successfully.",
            "data": ComplaintSerializer(complaint).data
        })


# 7. Customer Complaint Update
class UpdateComplaintAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        complaint_id = read_id(request.data, "complaint_id")

        complaint = get_object_or_404(
            Complaint.objects.filter(
                Q(raised_by=request.user)
                | Q(customer=request.user, raised_by__isnull=True)
            ),
            id=complaint_id,
            is_active=True
        )

        if complaint.status not in ["OPEN", "REJECTED"]:
            return Response({
                "success": False,
                "message": "Complaint cannot be updated in current status."
            }, status=status.HTTP_400_BAD_REQUEST)

        if "subject" in request.data:
            complaint.subject = read_text(request.data, "subject", max_length=200)

        if "description" in request.data:
            complaint.description = read_text(request.data, "description")

        complaint.save()

        return Response({
            "success": True,
            "message": "Complaint updated successfully.",
            "data": ComplaintSerializer(complaint).data
        })


# 8. Delete Complaint - Customer/Admin
class DeleteComplaintAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        complaint_id = read_id(request.data, "complaint_id")

        complaint = get_object_or_404(
            own_complaints(request.user, Complaint.objects.all()),
            id=complaint_id,
            is_active=True
        )

        if (
            not is_admin(request.user)
            and complaint.customer_id != request.user.id
            and complaint.raised_by_id != request.user.id
        ):
            return Response({
                "success": False,
                "message": "You cannot delete this complaint."
            }, status=status.HTTP_403_FORBIDDEN)

        if complaint.status in ["RESOLVED", "CLOSED"]:
            return Response({
                "success": False,
                "message": "Resolved or closed complaint cannot be deleted."
            }, status=status.HTTP_400_BAD_REQUEST)

        complaint.is_active = False
        complaint.save(update_fields=["is_active", "updated_at"])

        return Response({
            "success": True,
            "message": "Complaint deleted successfully."
        })


# 9. Filter Complaints by Status - Admin
class FilterComplaintsByStatusAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can filter complaints."
            }, status=status.HTTP_403_FORBIDDEN)

        complaint_status = request.query_params.get("status")

        complaints = own_complaints(
            request.user, Complaint.objects.filter(is_active=True))

        if complaint_status:
            complaints = complaints.filter(
                status=complaint_status.upper()
            )

        return Response({
            "success": True,
            "count": complaints.count(),
            "data": ComplaintSerializer(complaints, many=True).data
        })


# 10. Filter Complaints by Priority - Admin
class FilterComplaintsByPriorityAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can filter complaints."
            }, status=status.HTTP_403_FORBIDDEN)

        priority = request.query_params.get("priority")

        complaints = own_complaints(
            request.user, Complaint.objects.filter(is_active=True))

        if priority:
            complaints = complaints.filter(
                priority=priority.upper()
            )

        return Response({
            "success": True,
            "count": complaints.count(),
            "data": ComplaintSerializer(complaints, many=True).data
        })
