from django.db import IntegrityError
from django.shortcuts import get_object_or_404
from django.db.models import Avg, Count
from django.utils import timezone

from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework import status
from rest_framework.permissions import IsAuthenticated

from apps.assignments.models import Assignment
from apps.accounts.models import User

from .models import Rating
from .serializers import RatingSerializer


from apps.common.params import read_id
def is_admin(user):
    return user.role in ["SUPER_ADMIN", "CARETAKER_ADMIN"]


def own_ratings(user, queryset):
    """Caretaker admins see ratings only for their team."""
    if user.role != "CARETAKER_ADMIN":
        return queryset
    from apps.caretakers.team import team_user_ids
    return queryset.filter(caretaker_id__in=team_user_ids(user))


# 1. Create Rating - Customer
class CreateRatingAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        if request.user.role != "CUSTOMER":
            return Response({
                "success": False,
                "message": "Only Customer can submit rating."
            }, status=status.HTTP_403_FORBIDDEN)

        assignment_id = read_id(request.data, "assignment_id")
        rating_value = read_id(request.data, "rating")
        review = request.data.get("review", "")

        if not assignment_id or rating_value is None:
            return Response({
                "success": False,
                "message": "assignment_id and rating are required."
            }, status=status.HTTP_400_BAD_REQUEST)

        assignment = get_object_or_404(
            Assignment,
            id=assignment_id
        )

        if assignment.care_request.customer_id != request.user.id:
            return Response({
                "success": False,
                "message": "You cannot rate another customer's assignment."
            }, status=status.HTTP_403_FORBIDDEN)

        if assignment.status != "COMPLETED":
            return Response({
                "success": False,
                "message": "You can rate only completed assignments."
            }, status=status.HTTP_400_BAD_REQUEST)

        if Rating.objects.filter(assignment=assignment).exists():
            return Response({
                "success": False,
                "message": "Rating already exists for this assignment."
            }, status=status.HTTP_400_BAD_REQUEST)

        try:
            rating_value = int(rating_value)
        except (TypeError, ValueError):
            return Response({
                "success": False,
                "message": "Rating must be a number between 1 and 5."
            }, status=status.HTTP_400_BAD_REQUEST)

        if rating_value not in [1, 2, 3, 4, 5]:
            return Response({
                "success": False,
                "message": "Rating must be between 1 and 5."
            }, status=status.HTTP_400_BAD_REQUEST)

        try:
            rating_obj = Rating.objects.create(
                assignment=assignment,
                customer=request.user,
                caretaker=assignment.caretaker,
                rating=rating_value,
                review=review
            )
        except IntegrityError:
            return Response({
                "success": False,
                "message": "A rating already exists for this assignment."
            }, status=status.HTTP_400_BAD_REQUEST)

        return Response({
            "success": True,
            "message": "Rating submitted successfully. Waiting for admin approval.",
            "data": RatingSerializer(rating_obj).data
        }, status=status.HTTP_201_CREATED)


# 2. My Ratings - Customer
class MyRatingsAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):

        if request.user.role != "CUSTOMER":
            return Response({
                "success": False,
                "message": "Only Customer can view own ratings."
            }, status=status.HTTP_403_FORBIDDEN)

        ratings = Rating.objects.filter(
            customer=request.user,
            is_active=True
        )

        return Response({
            "success": True,
            "count": ratings.count(),
            "data": RatingSerializer(ratings, many=True).data
        })


# 3. All Ratings - Admin
class AllRatingsAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can view all ratings."
            }, status=status.HTTP_403_FORBIDDEN)

        ratings = own_ratings(
            request.user, Rating.objects.filter(is_active=True))

        return Response({
            "success": True,
            "count": ratings.count(),
            "data": RatingSerializer(ratings, many=True).data
        })


# 4. Rating Detail
class RatingDetailAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):

        rating_id = read_id(request.query_params, "rating_id")

        if not rating_id:
            return Response({
                "success": False,
                "message": "rating_id is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        rating_obj = get_object_or_404(
            own_ratings(request.user, Rating.objects.all()),
            id=rating_id,
            is_active=True
        )

        if (
            not is_admin(request.user)
            and rating_obj.customer_id != request.user.id
            and rating_obj.caretaker_id != request.user.id
        ):
            return Response({
                "success": False,
                "message": "You do not have permission."
            }, status=status.HTTP_403_FORBIDDEN)

        if (
            not is_admin(request.user)
            and not rating_obj.is_approved
            and rating_obj.customer_id != request.user.id
        ):
            return Response({
                "success": False,
                "message": "This rating is not approved yet."
            }, status=status.HTTP_403_FORBIDDEN)

        return Response({
            "success": True,
            "data": RatingSerializer(rating_obj).data
        })


# 5. Update Rating - Customer
class UpdateRatingAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        rating_id = read_id(request.data, "rating_id")

        if not rating_id:
            return Response({
                "success": False,
                "message": "rating_id is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        rating_obj = get_object_or_404(
            Rating,
            id=rating_id,
            customer=request.user,
            is_active=True
        )

        if rating_obj.is_approved:
            return Response({
                "success": False,
                "message": "Approved rating cannot be edited."
            }, status=status.HTTP_400_BAD_REQUEST)

        if "rating" in request.data:
            try:
                value = int(request.data["rating"])
            except (TypeError, ValueError):
                return Response({
                    "success": False,
                    "message": "Rating must be between 1 and 5."
                }, status=status.HTTP_400_BAD_REQUEST)

            if value not in [1, 2, 3, 4, 5]:
                return Response({
                    "success": False,
                    "message": "Rating must be between 1 and 5."
                }, status=status.HTTP_400_BAD_REQUEST)

            rating_obj.rating = value

        if "review" in request.data:
            rating_obj.review = request.data["review"]

        rating_obj.save()
        from apps.audit_logs.helpers import log_action
        log_action(request, "APPROVE", "RATINGS", rating_obj,
                   "Rating approved.")

        return Response({
            "success": True,
            "message": "Rating updated successfully.",
            "data": RatingSerializer(rating_obj).data
        })


# 6. Delete Rating - Customer or Admin
class DeleteRatingAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        rating_id = read_id(request.data, "rating_id")

        rating_obj = get_object_or_404(
            own_ratings(request.user, Rating.objects.all()),
            id=rating_id,
            is_active=True
        )

        if (
            not is_admin(request.user)
            and rating_obj.customer_id != request.user.id
        ):
            return Response({
                "success": False,
                "message": "You cannot delete this rating."
            }, status=status.HTTP_403_FORBIDDEN)

        rating_obj.is_active = False
        rating_obj.save(update_fields=["is_active", "updated_at"])

        return Response({
            "success": True,
            "message": "Rating deleted successfully."
        })


# 7. Approve Rating - Admin
class ApproveRatingAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can approve ratings."
            }, status=status.HTTP_403_FORBIDDEN)

        rating_id = read_id(request.data, "rating_id")
        rating_obj = get_object_or_404(
            own_ratings(request.user, Rating.objects.all()),
            id=rating_id,
            is_active=True
        )

        rating_obj.is_approved = True
        rating_obj.admin_response = request.data.get(
            "admin_response",
            rating_obj.admin_response
        )
        rating_obj.moderated_by = request.user
        rating_obj.moderated_at = timezone.now()
        rating_obj.save()
        from apps.audit_logs.helpers import log_action
        log_action(request, "APPROVE", "RATINGS", rating_obj,
                   "Rating approved.")

        return Response({
            "success": True,
            "message": "Rating approved successfully.",
            "data": RatingSerializer(rating_obj).data
        })


# 8. Reject Rating - Admin
class RejectRatingAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can reject ratings."
            }, status=status.HTTP_403_FORBIDDEN)

        rating_id = read_id(request.data, "rating_id")
        rating_obj = get_object_or_404(
            own_ratings(request.user, Rating.objects.all()),
            id=rating_id,
            is_active=True
        )

        rating_obj.is_approved = False
        rating_obj.admin_response = request.data.get(
            "admin_response",
            "Rating rejected by Admin."
        )
        rating_obj.moderated_by = request.user
        rating_obj.moderated_at = timezone.now()
        rating_obj.save()
        from apps.audit_logs.helpers import log_action
        log_action(request, "REJECT", "RATINGS", rating_obj,
                   "Rating rejected.")

        return Response({
            "success": True,
            "message": "Rating rejected successfully.",
            "data": RatingSerializer(rating_obj).data
        })


# 9. Caretaker Ratings - Caretaker
class CaretakerRatingsAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):

        if request.user.role != "CARETAKER":
            return Response({
                "success": False,
                "message": "Only Caretaker can view received ratings."
            }, status=status.HTTP_403_FORBIDDEN)

        ratings = Rating.objects.filter(
            caretaker=request.user,
            is_active=True,
            is_approved=True
        )

        return Response({
            "success": True,
            "count": ratings.count(),
            "data": RatingSerializer(ratings, many=True).data
        })


# 10. Caretaker Rating Summary - Admin
class CaretakerRatingSummaryAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can view rating summary."
            }, status=status.HTTP_403_FORBIDDEN)

        caretaker_id = read_id(request.query_params, "caretaker_id")

        if not caretaker_id:
            return Response({
                "success": False,
                "message": "caretaker_id is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        caretaker_qs = User.objects.filter(role="CARETAKER")
        if request.user.role == "CARETAKER_ADMIN":
            from apps.caretakers.team import team_user_ids
            caretaker_qs = caretaker_qs.filter(
                id__in=team_user_ids(request.user))
        caretaker = get_object_or_404(caretaker_qs, id=caretaker_id)

        summary = Rating.objects.filter(
            caretaker=caretaker,
            is_active=True,
            is_approved=True
        ).aggregate(
            average_rating=Avg("rating"),
            total_ratings=Count("id")
        )

        return Response({
            "success": True,
            "caretaker_id": caretaker.id,
            "caretaker_email": caretaker.email,
            "average_rating": round(
                summary["average_rating"] or 0, 2
            ),
            "total_ratings": summary["total_ratings"]
        })
