
from rest_framework.views import APIView
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework import status

from .models import LocationState, District, Taluka, Village
from .serializers import (
    StateSerializer,
    DistrictSerializer,
    TalukaSerializer,
    VillageSerializer,
)


READ_ROLES = [
    "SUPER_ADMIN",
    "CARETAKER_ADMIN",
    "CUSTOMER",
    "CARETAKER",
]


class LocationBaseAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def check_super_admin(self, request):
        return request.user.role == "SUPER_ADMIN"

    def check_read_access(self, request):
        return request.user.role in READ_ROLES

    def denied(self):
        return Response(
            {"success": False, "message": "Only Super Admin can perform this action."},
            status=status.HTTP_403_FORBIDDEN
        )


class StateCreateAPIView(LocationBaseAPIView):
    # Super Admin Panel
    def post(self, request):
        if not self.check_super_admin(request):
            return self.denied()

        serializer = StateSerializer(data=request.data)
        if serializer.is_valid():
            serializer.save(created_by=request.user)
            return Response({
                "success": True,
                "message": "State created successfully.",
                "data": serializer.data
            }, status=status.HTTP_201_CREATED)

        return Response({
            "success": False,
            "message": "Validation failed.",
            "errors": serializer.errors
        }, status=status.HTTP_400_BAD_REQUEST)


class StateListAPIView(LocationBaseAPIView):
    # Customer App, Caretaker App, Admin Panel, Super Admin Panel
    def post(self, request):
        if not self.check_read_access(request):
            return self.denied()

        queryset = LocationState.objects.filter(is_active=True)
        serializer = StateSerializer(queryset, many=True)
        return Response({"success": True, "data": serializer.data})


class StateDetailAPIView(LocationBaseAPIView):
    def post(self, request):
        if not self.check_read_access(request):
            return self.denied()

        obj = LocationState.objects.filter(
            id=request.data.get("state_id"), is_active=True
        ).first()

        if not obj:
            return Response(
                {"success": False, "message": "State not found."},
                status=status.HTTP_404_NOT_FOUND
            )

        return Response({
            "success": True,
            "data": StateSerializer(obj).data
        })


class StateUpdateAPIView(LocationBaseAPIView):
    def post(self, request):
        if not self.check_super_admin(request):
            return self.denied()

        obj = LocationState.objects.filter(
            id=request.data.get("state_id")
        ).first()

        if not obj:
            return Response(
                {"success": False, "message": "State not found."},
                status=status.HTTP_404_NOT_FOUND
            )

        serializer = StateSerializer(obj, data=request.data, partial=True)
        if serializer.is_valid():
            serializer.save()
            return Response({
                "success": True,
                "message": "State updated successfully.",
                "data": serializer.data
            })

        return Response({
            "success": False,
            "errors": serializer.errors
        }, status=status.HTTP_400_BAD_REQUEST)


class StateDeleteAPIView(LocationBaseAPIView):
    def post(self, request):
        if not self.check_super_admin(request):
            return self.denied()

        obj = LocationState.objects.filter(
            id=request.data.get("state_id")
        ).first()

        if not obj:
            return Response(
                {"success": False, "message": "State not found."},
                status=status.HTTP_404_NOT_FOUND
            )

        obj.is_active = False
        obj.save()

        return Response({
            "success": True,
            "message": "State deactivated successfully."
        })


class DistrictCreateAPIView(LocationBaseAPIView):
    def post(self, request):
        if not self.check_super_admin(request):
            return self.denied()

        serializer = DistrictSerializer(data=request.data)
        if serializer.is_valid():
            serializer.save()
            return Response({
                "success": True,
                "message": "District created successfully.",
                "data": serializer.data
            }, status=status.HTTP_201_CREATED)

        return Response({
            "success": False,
            "errors": serializer.errors
        }, status=status.HTTP_400_BAD_REQUEST)


class DistrictListAPIView(LocationBaseAPIView):
    def post(self, request):
        if not self.check_read_access(request):
            return self.denied()

        queryset = District.objects.filter(is_active=True)
        state_id = request.data.get("state_id")
        if state_id:
            queryset = queryset.filter(state_id=state_id)

        return Response({
            "success": True,
            "data": DistrictSerializer(queryset, many=True).data
        })


class DistrictDetailAPIView(LocationBaseAPIView):
    def post(self, request):
        if not self.check_read_access(request):
            return self.denied()

        obj = District.objects.filter(
            id=request.data.get("district_id"), is_active=True
        ).first()

        if not obj:
            return Response(
                {"success": False, "message": "District not found."},
                status=status.HTTP_404_NOT_FOUND
            )

        return Response({
            "success": True,
            "data": DistrictSerializer(obj).data
        })


class DistrictUpdateAPIView(LocationBaseAPIView):
    def post(self, request):
        if not self.check_super_admin(request):
            return self.denied()

        obj = District.objects.filter(
            id=request.data.get("district_id")
        ).first()

        if not obj:
            return Response(
                {"success": False, "message": "District not found."},
                status=status.HTTP_404_NOT_FOUND
            )

        serializer = DistrictSerializer(obj, data=request.data, partial=True)
        if serializer.is_valid():
            serializer.save()
            return Response({
                "success": True,
                "message": "District updated successfully.",
                "data": serializer.data
            })

        return Response({
            "success": False,
            "errors": serializer.errors
        }, status=status.HTTP_400_BAD_REQUEST)


class DistrictDeleteAPIView(LocationBaseAPIView):
    def post(self, request):
        if not self.check_super_admin(request):
            return self.denied()

        obj = District.objects.filter(
            id=request.data.get("district_id")
        ).first()

        if not obj:
            return Response(
                {"success": False, "message": "District not found."},
                status=status.HTTP_404_NOT_FOUND
            )

        obj.is_active = False
        obj.save()
        return Response({
            "success": True,
            "message": "District deactivated successfully."
        })


class TalukaCreateAPIView(LocationBaseAPIView):
    def post(self, request):
        if not self.check_super_admin(request):
            return self.denied()

        serializer = TalukaSerializer(data=request.data)
        if serializer.is_valid():
            serializer.save()
            return Response({
                "success": True,
                "message": "Taluka created successfully.",
                "data": serializer.data
            }, status=status.HTTP_201_CREATED)

        return Response({
            "success": False,
            "errors": serializer.errors
        }, status=status.HTTP_400_BAD_REQUEST)


class TalukaListAPIView(LocationBaseAPIView):
    def post(self, request):
        if not self.check_read_access(request):
            return self.denied()

        queryset = Taluka.objects.filter(is_active=True)
        district_id = request.data.get("district_id")
        if district_id:
            queryset = queryset.filter(district_id=district_id)

        return Response({
            "success": True,
            "data": TalukaSerializer(queryset, many=True).data
        })


class TalukaDetailAPIView(LocationBaseAPIView):
    def post(self, request):
        if not self.check_read_access(request):
            return self.denied()

        obj = Taluka.objects.filter(
            id=request.data.get("taluka_id"), is_active=True
        ).first()

        if not obj:
            return Response(
                {"success": False, "message": "Taluka not found."},
                status=status.HTTP_404_NOT_FOUND
            )

        return Response({
            "success": True,
            "data": TalukaSerializer(obj).data
        })


class TalukaUpdateAPIView(LocationBaseAPIView):
    def post(self, request):
        if not self.check_super_admin(request):
            return self.denied()

        obj = Taluka.objects.filter(
            id=request.data.get("taluka_id")
        ).first()

        if not obj:
            return Response(
                {"success": False, "message": "Taluka not found."},
                status=status.HTTP_404_NOT_FOUND
            )

        serializer = TalukaSerializer(obj, data=request.data, partial=True)
        if serializer.is_valid():
            serializer.save()
            return Response({
                "success": True,
                "message": "Taluka updated successfully.",
                "data": serializer.data
            })

        return Response({
            "success": False,
            "errors": serializer.errors
        }, status=status.HTTP_400_BAD_REQUEST)


class TalukaDeleteAPIView(LocationBaseAPIView):
    def post(self, request):
        if not self.check_super_admin(request):
            return self.denied()

        obj = Taluka.objects.filter(
            id=request.data.get("taluka_id")
        ).first()

        if not obj:
            return Response(
                {"success": False, "message": "Taluka not found."},
                status=status.HTTP_404_NOT_FOUND
            )

        obj.is_active = False
        obj.save()
        return Response({
            "success": True,
            "message": "Taluka deactivated successfully."
        })


class VillageCreateAPIView(LocationBaseAPIView):
    def post(self, request):
        if not self.check_super_admin(request):
            return self.denied()

        serializer = VillageSerializer(data=request.data)
        if serializer.is_valid():
            serializer.save()
            return Response({
                "success": True,
                "message": "Village created successfully.",
                "data": serializer.data
            }, status=status.HTTP_201_CREATED)

        return Response({
            "success": False,
            "errors": serializer.errors
        }, status=status.HTTP_400_BAD_REQUEST)


class VillageListAPIView(LocationBaseAPIView):
    def post(self, request):
        if not self.check_read_access(request):
            return self.denied()

        queryset = Village.objects.filter(is_active=True)
        taluka_id = request.data.get("taluka_id")
        if taluka_id:
            queryset = queryset.filter(taluka_id=taluka_id)

        return Response({
            "success": True,
            "data": VillageSerializer(queryset, many=True).data
        })


class VillageDetailAPIView(LocationBaseAPIView):
    def post(self, request):
        if not self.check_read_access(request):
            return self.denied()

        obj = Village.objects.filter(
            id=request.data.get("village_id"), is_active=True
        ).first()

        if not obj:
            return Response(
                {"success": False, "message": "Village not found."},
                status=status.HTTP_404_NOT_FOUND
            )

        return Response({
            "success": True,
            "data": VillageSerializer(obj).data
        })


class VillageUpdateAPIView(LocationBaseAPIView):
    def post(self, request):
        if not self.check_super_admin(request):
            return self.denied()

        obj = Village.objects.filter(
            id=request.data.get("village_id")
        ).first()

        if not obj:
            return Response(
                {"success": False, "message": "Village not found."},
                status=status.HTTP_404_NOT_FOUND
            )

        serializer = VillageSerializer(obj, data=request.data, partial=True)
        if serializer.is_valid():
            serializer.save()
            return Response({
                "success": True,
                "message": "Village updated successfully.",
                "data": serializer.data
            })

        return Response({
            "success": False,
            "errors": serializer.errors
        }, status=status.HTTP_400_BAD_REQUEST)


class VillageDeleteAPIView(LocationBaseAPIView):
    def post(self, request):
        if not self.check_super_admin(request):
            return self.denied()

        obj = Village.objects.filter(
            id=request.data.get("village_id")
        ).first()

        if not obj:
            return Response(
                {"success": False, "message": "Village not found."},
                status=status.HTTP_404_NOT_FOUND
            )

        obj.is_active = False
        obj.save()
        return Response({
            "success": True,
            "message": "Village deactivated successfully."
        })
