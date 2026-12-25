
from django.db import transaction
from django.db.models import Q
from django.core.exceptions import ValidationError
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
from apps.common.params import copy_request_data, read_id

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

        serializer = CaretakerProfileSerializer(data=request.data, context={"request": request})
        if serializer.is_valid():
            profile = serializer.save()
            return Response({
                "success": True,
                "message": "Caretaker profile created successfully.",
                "data": CaretakerProfileSerializer(profile, context={"request": request}).data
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
            try:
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
            except ValidationError:
                transaction.set_rollback(True)
                return Response({
                    "success": False,
                    "message": "Email or phone is already registered."
                }, status=status.HTTP_400_BAD_REQUEST)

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

            profile = CaretakerProfileSerializer(data=profile_data, context={"request": request})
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
            "data": CaretakerProfileSerializer(saved, context={"request": request}).data
        }, status=status.HTTP_201_CREATED)


class CaretakerListAPIView(CaretakerBaseAPIView):
    """Customer App / Caretaker App / Admin Panel / Super Admin Panel.

    Optional filters (query string on GET, body on POST):
    search, gender, min_age, max_age, verification_status, is_addicted,
    has_police_certificate, min_experience, language, skill,
    state_id, district_id, taluka_id, village_id."""

    def get(self, request):
        return self.post(request)

    def post(self, request):
        if not self.can_read(request):
            return self.denied()

        # A caretaker admin sees only the caretakers they added.
        queryset = self.scoped(
            request, CaretakerProfile.objects.filter(is_active=True)
        ).select_related("user")
        queryset = filter_caretakers(queryset, request)
        serializer = CaretakerProfileSerializer(queryset, many=True, context={"request": request})

        return Response({
            "success": True,
            "count": queryset.count(),
            "data": serializer.data
        })


def _param(request, key):
    value = request.query_params.get(key)
    if value in (None, "") and hasattr(request.data, "get"):
        value = request.data.get(key)
    return None if value in (None, "") else str(value).strip()


def _truthy(value):
    return str(value).lower() in ("1", "true", "yes", "y")


def filter_caretakers(queryset, request):
    from datetime import date

    search = _param(request, "search")
    if search:
        queryset = queryset.filter(
            Q(user__first_name__icontains=search)
            | Q(user__last_name__icontains=search)
            | Q(user__email__icontains=search)
            | Q(user__phone__icontains=search)
            | Q(employee_code__icontains=search)
        )
    gender = _param(request, "gender")
    if gender:
        queryset = queryset.filter(gender=gender.upper())
    status_ = _param(request, "verification_status")
    if status_:
        queryset = queryset.filter(verification_status=status_.upper())
    addicted = _param(request, "is_addicted")
    if addicted is not None:
        queryset = queryset.filter(is_addicted=_truthy(addicted))
    has_cert = _param(request, "has_police_certificate")
    if has_cert is not None:
        empty = Q(police_certificate="") | Q(police_certificate__isnull=True)
        queryset = queryset.exclude(empty) if _truthy(has_cert) else queryset.filter(empty)
    for key, field in (("language", "languages__icontains"), ("skill", "skills__icontains"),
                       ("state_id", "state_id"), ("district_id", "district_id"),
                       ("taluka_id", "taluka_id"), ("village_id", "village_id")):
        value = _param(request, key)
        if value:
            queryset = queryset.filter(**{field: value})
    min_exp = _param(request, "min_experience")
    if min_exp and min_exp.isdigit():
        queryset = queryset.filter(experience_years__gte=int(min_exp))

    today = date.today()

    def years_ago(years):
        try:
            return today.replace(year=today.year - years)
        except ValueError:  # 29 Feb
            return today.replace(year=today.year - years, day=28)

    min_age = _param(request, "min_age")
    if min_age and min_age.isdigit():
        queryset = queryset.filter(date_of_birth__lte=years_ago(int(min_age)))
    max_age = _param(request, "max_age")
    if max_age and max_age.isdigit():
        # born after (today - (max_age + 1) years)
        queryset = queryset.filter(date_of_birth__gt=years_ago(int(max_age) + 1))
    return queryset


class CaretakerDetailAPIView(CaretakerBaseAPIView):
    def post(self, request):
        if not self.can_read(request):
            return self.denied()

        profile = self.scoped(request, CaretakerProfile.objects.filter(
            id=read_id(request.data, "caretaker_id"),
            is_active=True
        )).first()

        if not profile:
            return self.not_found()

        return Response({
            "success": True,
            "data": CaretakerProfileSerializer(profile, context={"request": request}).data
        })


class UpdateCaretakerAPIView(CaretakerBaseAPIView):
    # Caretaker Admin Panel / Super Admin Panel
    def post(self, request):
        if not self.is_admin(request):
            return self.denied()

        profile = self.scoped(request, CaretakerProfile.objects.filter(
            id=read_id(request.data, "caretaker_id")
        )).first()

        if not profile:
            return self.not_found()

        data = copy_request_data(request)
        data.pop("caretaker_id", None)

        serializer = CaretakerProfileSerializer(
            profile, data=data, partial=True, context={"request": request})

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
            id=read_id(request.data, "caretaker_id")
        )).first()

        if not profile:
            return self.not_found()

        from apps.assignments.models import Assignment
        accepted = list(Assignment.objects.filter(
            caretaker=profile.user, status="ACCEPTED", is_active=True
        ).values_list("id", flat=True))
        if accepted:
            return Response({
                "success": False,
                "message": "Caretaker has accepted jobs: " + ", ".join(map(str, accepted)),
            }, status=status.HTTP_400_BAD_REQUEST)

        with transaction.atomic():
            profile = CaretakerProfile.objects.select_for_update().get(pk=profile.pk)
            profile.is_active = False
            profile.save(update_fields=["is_active", "updated_at"])
            profile.user.is_active = False
            profile.user.save(update_fields=["is_active"])

            offers = Assignment.objects.select_for_update().filter(
                caretaker=profile.user, status="ASSIGNED", is_active=True)
            for assignment in offers:
                assignment.status = "CANCELLED"
                assignment.save(update_fields=["status", "updated_at"])
                care_request = assignment.care_request
                if (
                    care_request.status == "ASSIGNED"
                    and not Assignment.objects.filter(
                        care_request=care_request, is_active=True,
                        status__in=["ASSIGNED", "ACCEPTED"]).exists()
                ):
                    care_request.status = "APPROVED"
                    care_request.save(update_fields=["status", "updated_at"])

            from rest_framework_simplejwt.token_blacklist.models import (
                BlacklistedToken, OutstandingToken,
            )
            for token in OutstandingToken.objects.filter(user=profile.user):
                BlacklistedToken.objects.get_or_create(token=token)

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
            "data": CaretakerProfileSerializer(profile, context={"request": request}).data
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

        data = copy_request_data(request)

        # Caretaker cannot change admin-controlled fields
        for field in [
            "user", "employee_code", "verification_status", "is_active"
        ]:
            data.pop(field, None)

        serializer = CaretakerProfileSerializer(
            profile, data=data, partial=True, context={"request": request})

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
            "data": CaretakerProfileSerializer(queryset, many=True, context={"request": request}).data
        })


class CaretakerLocationFilterAPIView(CaretakerBaseAPIView):
    # Caretaker Admin Panel / Super Admin Panel
    def post(self, request):
        if not self.is_admin(request):
            return self.denied()

        queryset = self.scoped(
            request, CaretakerProfile.objects.filter(is_active=True)
        )

        state_id = read_id(request.data, "state_id")
        district_id = read_id(request.data, "district_id")
        taluka_id = read_id(request.data, "taluka_id")
        village_id = read_id(request.data, "village_id")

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
            "data": CaretakerProfileSerializer(queryset, many=True, context={"request": request}).data
        })


class CaretakerVerificationAPIView(CaretakerBaseAPIView):
    # Caretaker Admin Panel / Super Admin Panel
    def post(self, request):
        if not self.is_admin(request):
            return self.denied()

        profile = self.scoped(request, CaretakerProfile.objects.filter(
            id=read_id(request.data, "caretaker_id")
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
