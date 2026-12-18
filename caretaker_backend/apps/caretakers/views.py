
from django.db import transaction
from django.db.models import Q
from django.contrib.auth import get_user_model
from rest_framework.views import APIView
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework import status

from .models import CaretakerProfile
from .serializers import (
    CaretakerProfileSerializer,
    CreateCaretakerAccountSerializer,
)

User = get_user_model()


ADMIN_ROLES = ["SUPER_ADMIN", "CARETAKER_ADMIN"]
READ_ROLES = [
    "SUPER_ADMIN",
    "CARETAKER_ADMIN",
    "CUSTOMER",
    "CARETAKER",
]


class CaretakerBaseAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def is_admin(self, request):
        return request.user.role in ADMIN_ROLES

    def can_read(self, request):
        return request.user.role in READ_ROLES

    def scoped(self, request, queryset):
        """A caretaker admin works only with the caretakers they added."""
        if request.user.role == "CARETAKER_ADMIN":
            return queryset.filter(created_by=request.user)
        return queryset

    def denied(self):
        return Response({
            "success": False,
            "message": "You do not have permission to perform this action."
        }, status=status.HTTP_403_FORBIDDEN)

    def not_found(self):
        return Response({
            "success": False,
            "message": "Caretaker not found."
        }, status=status.HTTP_404_NOT_FOUND)


class CreateCaretakerAPIView(CaretakerBaseAPIView):
    # Caretaker Admin Panel / Super Admin Panel
    def post(self, request):
        if not self.is_admin(request):
            return self.denied()

        serializer = CaretakerProfileSerializer(data=request.data)
        if serializer.is_valid():
            profile = serializer.save()
            return Response({
                "success": True,
                "message": "Caretaker profile created successfully.",
                "data": CaretakerProfileSerializer(profile).data
            }, status=status.HTTP_201_CREATED)

        return Response({
            "success": False,
            "errors": serializer.errors
        }, status=status.HTTP_400_BAD_REQUEST)


# ==========================================================
# API NAME: Create Caretaker Account (login + profile)
# URL: POST /api/caretakers/create-account/
# ACCESS: CARETAKER_ADMIN, SUPER_ADMIN
# USED BY: Caretaker Admin mobile app / Super Admin Panel
# PURPOSE: Creates the caretaker's login (role CARETAKER) and the
#          caretaker profile in one step. Either both are saved
#          or neither is.
# BODY (JSON or multipart):
#   email*, password*, first_name*, employee_code*,
#   last_name, phone, profile_photo (file) and any other
#   CaretakerProfile field (gender, state, district, ...)
# ==========================================================
class CreateCaretakerAccountAPIView(CaretakerBaseAPIView):

    ACCOUNT_FIELDS = {
        "email", "password", "first_name", "last_name", "phone", "otp",
    }

    def post(self, request):
        if not self.is_admin(request):
            return self.denied()

        account = CreateCaretakerAccountSerializer(data=request.data)
        if not account.is_valid():
            return Response({
                "success": False,
                "message": "Validation failed.",
                "errors": account.errors
            }, status=status.HTTP_400_BAD_REQUEST)

        data = account.validated_data

        # A caretaker admin must verify the caretaker's e-mail with the
        # OTP sent by registration/send-otp/.
        if request.user.role == "CARETAKER_ADMIN":
            from .team import check_registration_otp
            if not check_registration_otp(data["email"], request.data.get("otp")):
                return Response({
                    "success": False,
                    "message": "Invalid or expired OTP. Send a new OTP to the caretaker's email."
                }, status=status.HTTP_400_BAD_REQUEST)

        with transaction.atomic():
            user = User.objects.create_user(
                email=data["email"],
                password=data["password"],
                first_name=data["first_name"],
                last_name=data.get("last_name", ""),
                phone=data.get("phone") or None,
                role="CARETAKER",
                is_active=True,
                is_verified=request.user.role == "CARETAKER_ADMIN",
            )

            profile_data = {
                key: value
                for key, value in request.data.items()
                if key not in self.ACCOUNT_FIELDS
            }
            profile_data["user"] = user.id
            if not (data.get("employee_code") or "").strip():
                from .serializers import next_employee_code
                profile_data["employee_code"] = next_employee_code()
            if "profile_photo" in request.FILES:
                profile_data["profile_photo"] = request.FILES["profile_photo"]

            profile = CaretakerProfileSerializer(data=profile_data)
            if not profile.is_valid():
                # Undo the user created above.
                transaction.set_rollback(True)
                return Response({
                    "success": False,
                    "message": "Validation failed.",
                    "errors": profile.errors
                }, status=status.HTTP_400_BAD_REQUEST)

            saved = profile.save(created_by=request.user)

        return Response({
            "success": True,
            "message": "Caretaker account created successfully.",
            "data": CaretakerProfileSerializer(saved).data
        }, status=status.HTTP_201_CREATED)


class CaretakerListAPIView(CaretakerBaseAPIView):
    # Customer App / Caretaker App / Admin Panel / Super Admin Panel
    def post(self, request):
        if not self.can_read(request):
            return self.denied()

        # A caretaker admin sees only the caretakers they added.
        queryset = self.scoped(
            request, CaretakerProfile.objects.filter(is_active=True)
        )
        serializer = CaretakerProfileSerializer(queryset, many=True)

        return Response({
            "success": True,
            "count": queryset.count(),
            "data": serializer.data
        })


class CaretakerDetailAPIView(CaretakerBaseAPIView):
    def post(self, request):
        if not self.can_read(request):
            return self.denied()

        profile = self.scoped(request, CaretakerProfile.objects.filter(
            id=request.data.get("caretaker_id"),
            is_active=True
        )).first()

        if not profile:
            return self.not_found()

        return Response({
            "success": True,
            "data": CaretakerProfileSerializer(profile).data
        })


class UpdateCaretakerAPIView(CaretakerBaseAPIView):
    # Caretaker Admin Panel / Super Admin Panel
    def post(self, request):
        if not self.is_admin(request):
            return self.denied()

        profile = self.scoped(request, CaretakerProfile.objects.filter(
            id=request.data.get("caretaker_id")
        )).first()

        if not profile:
            return self.not_found()

        data = request.data.copy()
        data.pop("caretaker_id", None)

        serializer = CaretakerProfileSerializer(
            profile, data=data, partial=True
        )

        if serializer.is_valid():
            serializer.save()
            return Response({
                "success": True,
                "message": "Caretaker profile updated successfully.",
                "data": serializer.data
            })

        return Response({
            "success": False,
            "errors": serializer.errors
        }, status=status.HTTP_400_BAD_REQUEST)


class DeleteCaretakerAPIView(CaretakerBaseAPIView):
    # Caretaker Admin Panel / Super Admin Panel
    def post(self, request):
        if not self.is_admin(request):
            return self.denied()

        profile = self.scoped(request, CaretakerProfile.objects.filter(
            id=request.data.get("caretaker_id")
        )).first()

        if not profile:
            return self.not_found()

        profile.is_active = False
        profile.save()

        return Response({
            "success": True,
            "message": "Caretaker deactivated successfully."
        })


class MyCaretakerProfileAPIView(CaretakerBaseAPIView):
    # Caretaker Mobile App
    def post(self, request):
        if request.user.role != "CARETAKER":
            return self.denied()

        profile = CaretakerProfile.objects.filter(
            user=request.user,
            is_active=True
        ).first()

        if not profile:
            return self.not_found()

        return Response({
            "success": True,
            "data": CaretakerProfileSerializer(profile).data
        })


class UpdateMyCaretakerProfileAPIView(CaretakerBaseAPIView):
    # Caretaker Mobile App
    def post(self, request):
        if request.user.role != "CARETAKER":
            return self.denied()

        profile = CaretakerProfile.objects.filter(
            user=request.user,
            is_active=True
        ).first()

        if not profile:
            return self.not_found()

        data = request.data.copy()

        # Caretaker cannot change admin-controlled fields
        for field in [
            "user", "employee_code", "verification_status", "is_active"
        ]:
            data.pop(field, None)

        serializer = CaretakerProfileSerializer(
            profile, data=data, partial=True
        )

        if serializer.is_valid():
            # Name and mobile number live on the user account.
            user = request.user
            changed = []
            for field in ["first_name", "last_name", "phone"]:
                value = request.data.get(field)
                if value is not None and str(value).strip():
                    value = str(value).strip()
                    if field == "phone":
                        from apps.accounts.models import User
                        if not (value.isdigit() and len(value) == 10):
                            return Response({
                                "success": False,
                                "errors": {"phone": ["Enter a 10 digit mobile number."]}
                            }, status=status.HTTP_400_BAD_REQUEST)
                        if User.objects.filter(phone=value).exclude(id=user.id).exists():
                            return Response({
                                "success": False,
                                "errors": {"phone": ["This mobile number is already used."]}
                            }, status=status.HTTP_400_BAD_REQUEST)
                    setattr(user, field, value)
                    changed.append(field)
            if changed:
                user.save(update_fields=changed)
            serializer.instance.user = user
            serializer.save()
            return Response({
                "success": True,
                "message": "Your profile updated successfully.",
                "data": serializer.data
            })

        return Response({
            "success": False,
            "errors": serializer.errors
        }, status=status.HTTP_400_BAD_REQUEST)


class CaretakerSearchAPIView(CaretakerBaseAPIView):
    # Caretaker Admin Panel / Super Admin Panel
    def post(self, request):
        if not self.is_admin(request):
            return self.denied()

        search = request.data.get("search", "").strip()

        queryset = self.scoped(request, CaretakerProfile.objects.filter(
            is_active=True
        )).filter(
            Q(user__first_name__icontains=search)
            | Q(user__last_name__icontains=search)
            | Q(user__email__icontains=search)
            | Q(user__phone__icontains=search)
            | Q(employee_code__icontains=search)
        )

        return Response({
            "success": True,
            "count": queryset.count(),
            "data": CaretakerProfileSerializer(queryset, many=True).data
        })


class CaretakerLocationFilterAPIView(CaretakerBaseAPIView):
    # Caretaker Admin Panel / Super Admin Panel
    def post(self, request):
        if not self.is_admin(request):
            return self.denied()

        queryset = self.scoped(
            request, CaretakerProfile.objects.filter(is_active=True)
        )

        state_id = request.data.get("state_id")
        district_id = request.data.get("district_id")
        taluka_id = request.data.get("taluka_id")
        village_id = request.data.get("village_id")

        if state_id:
            queryset = queryset.filter(state_id=state_id)
        if district_id:
            queryset = queryset.filter(district_id=district_id)
        if taluka_id:
            queryset = queryset.filter(taluka_id=taluka_id)
        if village_id:
            queryset = queryset.filter(village_id=village_id)

        return Response({
            "success": True,
            "count": queryset.count(),
            "data": CaretakerProfileSerializer(queryset, many=True).data
        })


class CaretakerVerificationAPIView(CaretakerBaseAPIView):
    # Caretaker Admin Panel / Super Admin Panel
    def post(self, request):
        if not self.is_admin(request):
            return self.denied()

        profile = self.scoped(request, CaretakerProfile.objects.filter(
            id=request.data.get("caretaker_id")
        )).first()

        if not profile:
            return self.not_found()

        verification_status = request.data.get("verification_status")

        if verification_status not in ["PENDING", "VERIFIED", "REJECTED"]:
            return Response({
                "success": False,
                "message": "Invalid verification status."
            }, status=status.HTTP_400_BAD_REQUEST)

        profile.verification_status = verification_status
        profile.save()

        return Response({
            "success": True,
            "message": "Caretaker verification status updated successfully.",
            "verification_status": profile.verification_status
        })
