
from django.db.models import Q
from rest_framework.views import APIView
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework import status

from .models import LocationState, District, Taluka, Village
from apps.common.params import read_id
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


def page_params(request, default, maximum):
    def number(key, fallback):
        try:
            return max(0, int(request.data.get(key, fallback)))
        except (TypeError, ValueError):
            return fallback
    return min(number("limit", default) or default, maximum), number("offset", 0)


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
            id=read_id(request.data, "state_id"), is_active=True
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
            id=read_id(request.data, "state_id")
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
            id=read_id(request.data, "state_id")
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
        state_id = read_id(request.data, "state_id")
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
            id=read_id(request.data, "district_id"), is_active=True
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
            id=read_id(request.data, "district_id")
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
            id=read_id(request.data, "district_id")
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
        district_id = read_id(request.data, "district_id")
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
            id=read_id(request.data, "taluka_id"), is_active=True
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
            id=read_id(request.data, "taluka_id")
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
            id=read_id(request.data, "taluka_id")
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
    """Filters (all optional): taluka_id, district_id, no_taluka (true =
    villages of the district that have no taluka), pincode, search.
    There are ~165,000 villages, so results are paged: limit (default
    500, max 2000) and offset."""

    def post(self, request):
        if not self.check_read_access(request):
            return self.denied()

        queryset = Village.objects.filter(is_active=True).select_related(
            "taluka", "district__state"
        )
        taluka_id = read_id(request.data, "taluka_id", required=False)
        district_id = read_id(request.data, "district_id", required=False)
        pincode = str(request.data.get("pincode") or "").strip()
        search = str(request.data.get("search") or "").strip()
        no_taluka = str(request.data.get("no_taluka", "")).lower() in ("1", "true", "yes")

        if taluka_id:
            queryset = queryset.filter(taluka_id=taluka_id)
        if district_id:
            queryset = queryset.filter(district_id=district_id)
        if no_taluka:
            queryset = queryset.filter(taluka__isnull=True)
        if pincode:
            queryset = queryset.filter(pincode=pincode)
        if search:
            queryset = queryset.filter(
                Q(name__icontains=search) | Q(office_name__icontains=search)
                | Q(pincode__startswith=search)
            )

        limit, offset = page_params(request, default=500, maximum=2000)
        total = queryset.count()
        return Response({
            "success": True,
            "count": total,
            "limit": limit,
            "offset": offset,
            "data": VillageSerializer(queryset[offset:offset + limit], many=True).data
        })


class PincodeLookupAPIView(LocationBaseAPIView):
    """Pincode -> everything for an address form.

    POST /api/locations/pincode/lookup/  {"pincode": "411018"}
    GET  /api/locations/pincode/lookup/?pincode=411018

    state / district / taluka: the one to pre-fill (the most common for
    this pincode; taluka is null when it has none or there are several).
    states / districts / talukas: every one the pincode touches
    (about 1,250 pincodes cross a district border).
    villages: every village / post office with this pincode."""

    def get(self, request):
        return self.lookup(request, request.query_params.get("pincode"))

    def post(self, request):
        return self.lookup(request, request.data.get("pincode"))

    def lookup(self, request, pincode):
        if not self.check_read_access(request):
            return self.denied()

        pincode = str(pincode or "").strip()
        if len(pincode) != 6 or not pincode.isdigit():
            return Response(
                {"success": False, "message": "Pincode must contain exactly 6 digits."},
                status=status.HTTP_400_BAD_REQUEST
            )

        villages = list(
            Village.objects.filter(pincode=pincode, is_active=True)
            .select_related("taluka", "district__state")
            .order_by("name", "id")
        )
        if not villages:
            return Response(
                {"success": False, "message": "Pincode not found."},
                status=status.HTTP_404_NOT_FOUND
            )

        def most_common(items):
            counts = {}
            for item in items:
                counts[item] = counts.get(item, 0) + 1
            return max(counts, key=counts.get)

        districts = {v.district_id: v.district for v in villages}
        talukas = {v.taluka_id: v.taluka for v in villages if v.taluka_id}
        district = districts[most_common([v.district_id for v in villages])]
        district_talukas = {v.taluka_id for v in villages
                            if v.district_id == district.id and v.taluka_id}
        taluka = talukas[district_talukas.pop()] if len(district_talukas) == 1 else None
        states = {d.state_id: d.state for d in districts.values()}

        return Response({
            "success": True,
            "data": {
                "pincode": pincode,
                "state": {"id": district.state_id, "name": district.state.name,
                          "code": district.state.code},
                "district": {"id": district.id, "name": district.name},
                "taluka": {"id": taluka.id, "name": taluka.name} if taluka else None,
                "states": [{"id": st.id, "name": st.name} for st in states.values()],
                "districts": [{"id": d.id, "name": d.name, "state_id": d.state_id}
                              for d in districts.values()],
                "talukas": [{"id": t.id, "name": t.name, "district_id": t.district_id}
                            for t in talukas.values()],
                "village_count": len(villages),
                "villages": VillageSerializer(villages, many=True).data,
            }
        })


class VillageDetailAPIView(LocationBaseAPIView):
    def post(self, request):
        if not self.check_read_access(request):
            return self.denied()

        obj = Village.objects.filter(
            id=read_id(request.data, "village_id"), is_active=True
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
            id=read_id(request.data, "village_id")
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
            id=read_id(request.data, "village_id")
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
