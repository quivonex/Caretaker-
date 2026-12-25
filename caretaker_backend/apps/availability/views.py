
from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework import status
from rest_framework.permissions import IsAuthenticated
from django.shortcuts import get_object_or_404

from .models import CaretakerAvailability
from .serializers import CaretakerAvailabilitySerializer


def own_availability(user, queryset):
    if user.role != "CARETAKER_ADMIN":
        return queryset
    from apps.caretakers.team import team_user_ids
    return queryset.filter(caretaker_id__in=team_user_ids(user))


# API 1: Create Availability
class CreateAvailabilityAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if request.user.role != "CARETAKER":
            return Response({
                "success": False,
                "message": "Only Caretaker can create availability."
            }, status=status.HTTP_403_FORBIDDEN)

        serializer = CaretakerAvailabilitySerializer(data=request.data)

        if serializer.is_valid():
            serializer.save(caretaker=request.user)
            return Response({
                "success": True,
                "message": "Availability created successfully.",
                "data": serializer.data
            }, status=status.HTTP_201_CREATED)

        return Response({
            "success": False,
            "message": "Invalid availability details.",
            "errors": serializer.errors
        }, status=status.HTTP_400_BAD_REQUEST)


# API 2: My Availability
class MyAvailabilityAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if request.user.role != "CARETAKER":
            return Response({
                "success": False,
                "message": "Only Caretaker can view own availability."
            }, status=status.HTTP_403_FORBIDDEN)

        queryset = CaretakerAvailability.objects.filter(
            caretaker=request.user
        )

        serializer = CaretakerAvailabilitySerializer(queryset, many=True)

        return Response({
            "success": True,
            "data": serializer.data
        })


# API 3: All Availability
class AllAvailabilityAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if request.user.role not in ["SUPER_ADMIN", "CARETAKER_ADMIN"]:
            return Response({
                "success": False,
                "message": "You do not have permission to view all availability."
            }, status=status.HTTP_403_FORBIDDEN)

        queryset = own_availability(
            request.user,
            CaretakerAvailability.objects.select_related("caretaker").all())

        serializer = CaretakerAvailabilitySerializer(queryset, many=True)

        return Response({
            "success": True,
            "data": serializer.data
        })


# API 4: Update Availability
class UpdateAvailabilityAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if request.user.role != "CARETAKER":
            return Response({
                "success": False,
                "message": "Only Caretaker can update own availability."
            }, status=status.HTTP_403_FORBIDDEN)

        availability_id = request.data.get("availability_id")

        if not availability_id:
            return Response({
                "success": False,
                "message": "availability_id is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        availability = get_object_or_404(
            CaretakerAvailability,
            id=availability_id,
            caretaker=request.user
        )

        serializer = CaretakerAvailabilitySerializer(
            availability,
            data=request.data,
            partial=True
        )

        if serializer.is_valid():
            serializer.save()
            return Response({
                "success": True,
                "message": "Availability updated successfully.",
                "data": serializer.data
            })

        return Response({
            "success": False,
            "message": "Invalid availability details.",
            "errors": serializer.errors
        }, status=status.HTTP_400_BAD_REQUEST)


# API 5: Delete Availability
class DeleteAvailabilityAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if request.user.role != "CARETAKER":
            return Response({
                "success": False,
                "message": "Only Caretaker can delete own availability."
            }, status=status.HTTP_403_FORBIDDEN)

        availability_id = request.data.get("availability_id")

        if not availability_id:
            return Response({
                "success": False,
                "message": "availability_id is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        availability = get_object_or_404(
            CaretakerAvailability,
            id=availability_id,
            caretaker=request.user
        )

        availability.delete()

        return Response({
            "success": True,
            "message": "Availability deleted successfully."
        }, status=status.HTTP_200_OK)


# API 6: Change Availability Status
class ChangeAvailabilityStatusAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if request.user.role != "CARETAKER":
            return Response({
                "success": False,
                "message": "Only Caretaker can change own availability status."
            }, status=status.HTTP_403_FORBIDDEN)

        availability_id = request.data.get("availability_id")
        is_available = request.data.get("is_available")

        if not availability_id:
            return Response({
                "success": False,
                "message": "availability_id is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        if not isinstance(is_available, bool):
            return Response({
                "success": False,
                "message": "is_available must be true or false."
            }, status=status.HTTP_400_BAD_REQUEST)

        availability = get_object_or_404(
            CaretakerAvailability,
            id=availability_id,
            caretaker=request.user
        )

        availability.is_available = is_available
        availability.save(update_fields=["is_available", "updated_at"])

        return Response({
            "success": True,
            "message": "Availability status updated successfully.",
            "data": CaretakerAvailabilitySerializer(availability).data
        }, status=status.HTTP_200_OK)


# API 7: Filter Availability By Caretaker
class FilterAvailabilityByCaretakerAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if request.user.role not in ["SUPER_ADMIN", "CARETAKER_ADMIN"]:
            return Response({
                "success": False,
                "message": "Only Admin can filter availability by caretaker."
            }, status=status.HTTP_403_FORBIDDEN)

        caretaker_id = request.data.get("caretaker_id")

        if not caretaker_id:
            return Response({
                "success": False,
                "message": "caretaker_id is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        queryset = own_availability(
            request.user,
            CaretakerAvailability.objects.filter(
                caretaker_id=caretaker_id,
                caretaker__role="CARETAKER"
            ).select_related("caretaker"))

        serializer = CaretakerAvailabilitySerializer(
            queryset, many=True
        )

        return Response({
            "success": True,
            "data": serializer.data
        }, status=status.HTTP_200_OK)


# API 8: Filter Availability By Day
class FilterAvailabilityByDayAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if request.user.role not in ["SUPER_ADMIN", "CARETAKER_ADMIN"]:
            return Response({
                "success": False,
                "message": "Only Admin can filter availability by day."
            }, status=status.HTTP_403_FORBIDDEN)

        day = request.data.get("day")

        valid_days = [
            "MONDAY", "TUESDAY", "WEDNESDAY",
            "THURSDAY", "FRIDAY", "SATURDAY", "SUNDAY"
        ]

        if not day:
            return Response({
                "success": False,
                "message": "day is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        day = str(day).upper()

        if day not in valid_days:
            return Response({
                "success": False,
                "message": "Invalid day. Please provide a valid weekday."
            }, status=status.HTTP_400_BAD_REQUEST)

        queryset = own_availability(
            request.user,
            CaretakerAvailability.objects.filter(day=day).select_related(
                "caretaker"))

        serializer = CaretakerAvailabilitySerializer(
            queryset, many=True
        )

        return Response({
            "success": True,
            "data": serializer.data
        }, status=status.HTTP_200_OK)
