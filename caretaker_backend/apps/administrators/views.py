
from django.core.exceptions import ValidationError
from django.db import transaction
from django.shortcuts import get_object_or_404
from django.contrib.auth import get_user_model

from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework import status
from rest_framework.permissions import IsAuthenticated

from .models import AdministratorProfile, AdminRegionAssignment
from apps.common.params import read_bool, read_id
from apps.common.conflicts import check_last_updated
from .serializers import (
    CreateAdministratorSerializer,
    AdministratorListSerializer,
    UpdateAdministratorSerializer,
    AdminRegionAssignmentSerializer,
)

User = get_user_model()


class SuperAdminOnlyAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def is_super_admin(self, request):
        return request.user.role == "SUPER_ADMIN"

    def forbidden_response(self):
        return Response({
            "success": False,
            "message": "Only Super Admin can perform this action."
        }, status=status.HTTP_403_FORBIDDEN)


# 1. Create Caretaker Admin
# Client: Super Admin Panel
class CreateCaretakerAdminAPIView(SuperAdminOnlyAPIView):

    @transaction.atomic
    def post(self, request):

        if not self.is_super_admin(request):
            return self.forbidden_response()

        serializer = CreateAdministratorSerializer(data=request.data)

        if not serializer.is_valid():
            return Response({
                "success": False,
                "message": "Validation failed.",
                "errors": serializer.errors
            }, status=status.HTTP_400_BAD_REQUEST)

        data = serializer.validated_data

        try:
            user = User.objects.create_user(
                email=data["email"],
                password=data["password"],
                phone=data.get("phone") or None,
                first_name=data["first_name"],
                last_name=data.get("last_name", ""),
                role="CARETAKER_ADMIN",
                is_active=True
            )
        except ValidationError:
            return Response({
                "success": False,
                "message": "Email or phone is already registered."
            }, status=status.HTTP_400_BAD_REQUEST)

        profile = AdministratorProfile.objects.create(
            user=user,
            employee_code=data["employee_code"],
            designation=data.get("designation", "Caretaker Admin"),
            joining_date=data.get("joining_date")
        )
        from apps.audit_logs.helpers import log_action
        log_action(request, "CREATE", "ADMINISTRATORS", profile,
                   "Caretaker admin created.")

        return Response({
            "success": True,
            "message": "Caretaker Admin created successfully.",
            "data": AdministratorListSerializer(profile).data
        }, status=status.HTTP_201_CREATED)


# 2. List Caretaker Admins
# Client: Super Admin Panel
class ListCaretakerAdminsAPIView(SuperAdminOnlyAPIView):

    def post(self, request):

        if not self.is_super_admin(request):
            return self.forbidden_response()

        profiles = AdministratorProfile.objects.select_related(
            "user"
        ).all()

        serializer = AdministratorListSerializer(
            profiles, many=True
        )

        return Response({
            "success": True,
            "message": "Caretaker Admin list fetched successfully.",
            "count": profiles.count(),
            "data": serializer.data
        }, status=status.HTTP_200_OK)


# 3. Caretaker Admin Detail
# Client: Super Admin Panel
class CaretakerAdminDetailAPIView(SuperAdminOnlyAPIView):

    def post(self, request):

        if not self.is_super_admin(request):
            return self.forbidden_response()

        admin_id = read_id(request.data, "admin_id")

        if not admin_id:
            return Response({
                "success": False,
                "message": "admin_id is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        profile = get_object_or_404(
            AdministratorProfile.objects.select_related("user"),
            pk=admin_id
        )

        return Response({
            "success": True,
            "message": "Caretaker Admin details fetched successfully.",
            "data": AdministratorListSerializer(profile).data
        }, status=status.HTTP_200_OK)


# 4. Update Caretaker Admin
# Client: Super Admin Panel
class UpdateCaretakerAdminAPIView(SuperAdminOnlyAPIView):

    @transaction.atomic
    def post(self, request):

        if not self.is_super_admin(request):
            return self.forbidden_response()

        admin_id = read_id(request.data, "admin_id")

        if not admin_id:
            return Response({
                "success": False,
                "message": "admin_id is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        profile = get_object_or_404(
            AdministratorProfile.objects.select_related("user"),
            pk=admin_id
        )

        if not check_last_updated(request, profile):
            return Response({
                "success": False,
                "message": "Someone else changed this record. Please open it again."
            }, status=status.HTTP_409_CONFLICT)

        serializer = UpdateAdministratorSerializer(
            data=request.data,
            partial=True,
            context={"profile": profile}
        )

        if not serializer.is_valid():
            return Response({
                "success": False,
                "message": "Validation failed.",
                "errors": serializer.errors
            }, status=status.HTTP_400_BAD_REQUEST)

        data = serializer.validated_data
        user = profile.user

        for field in ["first_name", "last_name", "phone"]:
            if field in data:
                value = data[field]
                setattr(user, field, value or None if field == "phone" else value)

        user.save()

        for field in [
            "employee_code", "designation", "joining_date"
        ]:
            if field in data:
                setattr(profile, field, data[field])

        profile.save()
        from apps.audit_logs.helpers import log_action
        log_action(request, "UPDATE", "ADMINISTRATORS", profile,
                   "Caretaker admin updated.")

        return Response({
            "success": True,
            "message": "Caretaker Admin updated successfully.",
            "data": AdministratorListSerializer(profile).data
        }, status=status.HTTP_200_OK)


# 5. Delete / Deactivate Caretaker Admin (Soft Delete)
# Client: Super Admin Panel
class DeleteCaretakerAdminAPIView(SuperAdminOnlyAPIView):

    @transaction.atomic
    def post(self, request):

        if not self.is_super_admin(request):
            return self.forbidden_response()

        admin_id = read_id(request.data, "admin_id")

        if not admin_id:
            return Response({
                "success": False,
                "message": "admin_id is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        profile = get_object_or_404(
            AdministratorProfile.objects.select_related("user"),
            pk=admin_id
        )

        profile.is_active = False
        profile.save(update_fields=["is_active", "updated_at"])

        profile.user.is_active = False
        profile.user.save(update_fields=["is_active"])
        from apps.audit_logs.helpers import log_action
        log_action(request, "DELETE", "ADMINISTRATORS", profile,
                   "Caretaker admin deactivated.")

        return Response({
            "success": True,
            "message": "Caretaker Admin deactivated successfully."
        }, status=status.HTTP_200_OK)


# 6. Assign Region
# Client: Super Admin Panel
class AssignAdminRegionAPIView(SuperAdminOnlyAPIView):

    def post(self, request):

        if not self.is_super_admin(request):
            return self.forbidden_response()

        admin_id = read_id(request.data, "admin_id")

        if not admin_id:
            return Response({
                "success": False,
                "message": "admin_id is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        profile = get_object_or_404(
            AdministratorProfile, pk=admin_id
        )

        serializer = AdminRegionAssignmentSerializer(
            data=request.data
        )

        if not serializer.is_valid():
            return Response({
                "success": False,
                "message": "Invalid region details.",
                "errors": serializer.errors
            }, status=status.HTTP_400_BAD_REQUEST)

        assignment = serializer.save(
            administrator=profile,
            assigned_by=request.user
        )

        return Response({
            "success": True,
            "message": "Region assigned successfully.",
            "data": AdminRegionAssignmentSerializer(assignment).data
        }, status=status.HTTP_201_CREATED)


# 7. Update Assigned Region
# Client: Super Admin Panel
class UpdateAdminRegionAPIView(SuperAdminOnlyAPIView):

    def post(self, request):

        if not self.is_super_admin(request):
            return self.forbidden_response()

        assignment_id = read_id(request.data, "assignment_id")

        if not assignment_id:
            return Response({
                "success": False,
                "message": "assignment_id is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        assignment = get_object_or_404(
            AdminRegionAssignment,
            pk=assignment_id
        )

        serializer = AdminRegionAssignmentSerializer(
            assignment,
            data=request.data,
            partial=True
        )

        if not serializer.is_valid():
            return Response({
                "success": False,
                "message": "Invalid region details.",
                "errors": serializer.errors
            }, status=status.HTTP_400_BAD_REQUEST)

        assignment = serializer.save()

        return Response({
            "success": True,
            "message": "Assigned region updated successfully.",
            "data": AdminRegionAssignmentSerializer(assignment).data
        }, status=status.HTTP_200_OK)


# 8. My Assigned Region
# Client: Caretaker Admin Panel
# Super Admin may pass admin_id to inspect another admin's regions.
class MyAssignedRegionAPIView(APIView):

    permission_classes = [IsAuthenticated]

    def post(self, request):

        if request.user.role == "CARETAKER_ADMIN":
            profile = get_object_or_404(
                AdministratorProfile,
                user=request.user
            )

        elif request.user.role == "SUPER_ADMIN":
            admin_id = read_id(request.data, "admin_id")

            if not admin_id:
                return Response({
                    "success": False,
                    "message": "Super Admin must provide admin_id."
                }, status=status.HTTP_400_BAD_REQUEST)

            profile = get_object_or_404(
                AdministratorProfile,
                pk=admin_id
            )
        else:
            return Response({
                "success": False,
                "message": "You are not allowed to view assigned regions."
            }, status=status.HTTP_403_FORBIDDEN)

        assignments = AdminRegionAssignment.objects.filter(
            administrator=profile,
            is_active=True
        ).select_related(
            "state", "district", "taluka", "village"
        )

        serializer = AdminRegionAssignmentSerializer(
            assignments, many=True
        )

        return Response({
            "success": True,
            "message": "Assigned regions fetched successfully.",
            "count": assignments.count(),
            "data": serializer.data
        }, status=status.HTTP_200_OK)


# 9. Filter Caretaker Admins by Location
# Client: Super Admin Panel
class FilterAdminsByLocationAPIView(SuperAdminOnlyAPIView):

    def post(self, request):

        if not self.is_super_admin(request):
            return self.forbidden_response()

        state_id = read_id(request.data, "state")
        district_id = read_id(request.data, "district")
        taluka_id = read_id(request.data, "taluka")
        village_id = read_id(request.data, "village")

        assignments = AdminRegionAssignment.objects.filter(
            is_active=True
        )

        if state_id:
            assignments = assignments.filter(state_id=state_id)

        if district_id:
            assignments = assignments.filter(district_id=district_id)

        if taluka_id:
            assignments = assignments.filter(taluka_id=taluka_id)

        if village_id:
            assignments = assignments.filter(village_id=village_id)

        profiles = AdministratorProfile.objects.filter(
            region_assignments__in=assignments
        ).select_related("user").distinct()

        serializer = AdministratorListSerializer(
            profiles, many=True
        )

        return Response({
            "success": True,
            "message": "Caretaker Admins filtered successfully.",
            "count": profiles.count(),
            "data": serializer.data
        }, status=status.HTTP_200_OK)


# 10. Activate / Deactivate Caretaker Admin
# Client: Super Admin Panel
class ChangeCaretakerAdminStatusAPIView(SuperAdminOnlyAPIView):

    @transaction.atomic
    def post(self, request):

        if not self.is_super_admin(request):
            return self.forbidden_response()

        admin_id = read_id(request.data, "admin_id")
        is_active = read_bool(request.data, "is_active")

        if admin_id is None or is_active is None:
            return Response({
                "success": False,
                "message": "admin_id and is_active are required."
            }, status=status.HTTP_400_BAD_REQUEST)

        profile = get_object_or_404(
            AdministratorProfile.objects.select_related("user"),
            pk=admin_id
        )

        profile.is_active = is_active
        profile.save(update_fields=["is_active", "updated_at"])

        profile.user.is_active = is_active
        profile.user.save(update_fields=["is_active"])

        return Response({
            "success": True,
            "message": (
                "Caretaker Admin activated successfully."
                if is_active
                else "Caretaker Admin deactivated successfully."
            ),
            "data": {
                "admin_id": profile.id,
                "is_active": profile.is_active
            }
        }, status=status.HTTP_200_OK)


# ---------- Caretaker admin: own profile (with bank details) ----------
import re  # noqa: E402
from apps.common.media import sign_file_data  # noqa: E402

from rest_framework import serializers as _s  # noqa: E402

from .models import AdministratorProfile as _Profile  # noqa: E402


class MyAdminProfileSerializer(_s.ModelSerializer):
    email = _s.EmailField(source="user.email", read_only=True)
    first_name = _s.CharField(source="user.first_name", read_only=True)
    last_name = _s.CharField(source="user.last_name", read_only=True)
    phone = _s.CharField(source="user.phone", read_only=True)
    role = _s.CharField(source="user.role", read_only=True)
    team_size = _s.SerializerMethodField()

    def to_representation(self, instance):
        data = super().to_representation(instance)
        return sign_file_data(data, instance, ["profile_photo"])

    class Meta:
        model = _Profile
        fields = [
            "id", "email", "first_name", "last_name", "phone", "role",
            "employee_code", "designation", "joining_date", "profile_photo",
            "address", "city", "pincode",
            "bank_account_holder", "bank_name", "bank_account_number",
            "bank_ifsc", "upi_id", "team_size", "is_active",
        ]
        read_only_fields = ["id", "employee_code", "designation",
                            "joining_date", "is_active"]

    def get_team_size(self, obj):
        from apps.caretakers.team import team_profiles
        return team_profiles(obj.user).filter(is_active=True).count()

    def validate_bank_ifsc(self, v):
        v = (v or "").strip().upper()
        if v and not re.fullmatch(r"[A-Z]{4}0[A-Z0-9]{6}", v):
            raise _s.ValidationError("Enter a valid IFSC code (e.g. SBIN0001234).")
        return v

    def validate_bank_account_number(self, v):
        v = (v or "").replace(" ", "")
        if v and not (v.isdigit() and 9 <= len(v) <= 18):
            raise _s.ValidationError("Account number must be 9 to 18 digits.")
        return v

    def validate_upi_id(self, v):
        v = (v or "").strip()
        if v and not re.fullmatch(
                r"[A-Za-z0-9.\-_]{2,256}@[A-Za-z][A-Za-z0-9]{1,64}", v):
            raise _s.ValidationError("Enter a valid UPI ID.")
        return v

    def validate_pincode(self, v):
        if v and not (v.isdigit() and len(v) == 6):
            raise _s.ValidationError("Pincode must be 6 digits.")
        return v


def _my_admin_profile(user):
    profile = _Profile.objects.filter(user=user).first()
    if profile is None and user.role == "CARETAKER_ADMIN":
        profile = _Profile.objects.create(user=user, employee_code=f"CA-{user.id:05d}")
    return profile


class MyAdminProfileAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if request.user.role != "CARETAKER_ADMIN":
            return Response({"success": False, "message": "Only Caretaker Admin."},
                            status=status.HTTP_403_FORBIDDEN)
        profile = _my_admin_profile(request.user)
        return Response({"success": True,
                         "data": MyAdminProfileSerializer(profile).data})


class UpdateMyAdminProfileAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if request.user.role != "CARETAKER_ADMIN":
            return Response({"success": False, "message": "Only Caretaker Admin."},
                            status=status.HTTP_403_FORBIDDEN)
        profile = _my_admin_profile(request.user)
        serializer = MyAdminProfileSerializer(profile, data=request.data, partial=True)
        if not serializer.is_valid():
            return Response({"success": False, "message": "Validation failed.",
                             "errors": serializer.errors},
                            status=status.HTTP_400_BAD_REQUEST)
        user = request.user
        changed = []
        for field in ["first_name", "last_name", "phone"]:
            value = request.data.get(field)
            if value is not None and str(value).strip():
                value = str(value).strip()
                if field == "phone":
                    from apps.accounts.models import User
                    if not (value.isdigit() and len(value) == 10):
                        return Response({"success": False,
                                         "errors": {"phone": ["Enter a 10 digit mobile number."]}},
                                        status=status.HTTP_400_BAD_REQUEST)
                    if User.objects.filter(phone=value).exclude(id=user.id).exists():
                        return Response({"success": False,
                                         "errors": {"phone": ["This mobile number is already used."]}},
                                        status=status.HTTP_400_BAD_REQUEST)
                setattr(user, field, value)
                changed.append(field)
        if changed:
            user.save(update_fields=changed)
        serializer.instance.user = user
        serializer.save()
        return Response({"success": True, "message": "Profile updated.",
                         "data": serializer.data})
