from django.db import IntegrityError, transaction

from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework import status
from rest_framework.permissions import IsAuthenticated

from .models import ServiceCategory, CareService
from apps.common.params import read_id
from apps.common.conflicts import check_last_updated
from .serializers import (
    ServiceCategorySerializer,
    CareServiceSerializer,
)


# ==========================================================
# SUPER ADMIN PERMISSION
# For: Super Admin Panel
# CARETAKER ADMIN: Not Allowed
# CUSTOMER APP: Not Allowed
# ==========================================================

class SuperAdminAPIView(APIView):

    permission_classes = [IsAuthenticated]

    def check_super_admin(self, request):
        if request.user.role != "SUPER_ADMIN":
            return Response({
                "success": False,
                "message": "Only Super Admin can perform this action."
            }, status=status.HTTP_403_FORBIDDEN)

        return None


# ==========================================================
# CUSTOMER / CARETAKER READ PERMISSION
# For: Customer Mobile App, Caretaker Mobile App
# CARETAKER ADMIN: Read Only
# SUPER ADMIN: Read Only
# ==========================================================

class ServiceReadAPIView(APIView):

    permission_classes = [IsAuthenticated]

    def check_read_permission(self, request):
        allowed_roles = [
            "CUSTOMER",
            "CARETAKER",
            "CARETAKER_ADMIN",
            "SUPER_ADMIN",
        ]

        if request.user.role not in allowed_roles:
            return Response({
                "success": False,
                "message": "You do not have permission to view services."
            }, status=status.HTTP_403_FORBIDDEN)

        return None


# ==========================================================
# API 01: CREATE SERVICE CATEGORY
# For: Super Admin Panel
# CARETAKER ADMIN: Not Allowed
# CUSTOMER APP: Not Allowed
# ==========================================================

class CreateServiceCategoryAPIView(SuperAdminAPIView):

    def post(self, request):

        error = self.check_super_admin(request)
        if error:
            return error

        serializer = ServiceCategorySerializer(data=request.data)

        if serializer.is_valid():

            category = serializer.save(created_by=request.user)
            from apps.audit_logs.helpers import log_action
            log_action(request, "CREATE", "SERVICES", category,
                       "Service category created.")

            return Response({
                "success": True,
                "message": "Service category created successfully.",
                "data": ServiceCategorySerializer(category).data
            }, status=status.HTTP_201_CREATED)

        return Response({
            "success": False,
            "message": "Validation failed.",
            "errors": serializer.errors
        }, status=status.HTTP_400_BAD_REQUEST)


# ==========================================================
# API 02: LIST SERVICE CATEGORIES
# For: Customer Mobile App, Caretaker Mobile App
# CARETAKER ADMIN: Read Only
# SUPER ADMIN: Read Only
# ==========================================================

class ServiceCategoryListAPIView(ServiceReadAPIView):

    def post(self, request):

        error = self.check_read_permission(request)
        if error:
            return error

        categories = ServiceCategory.objects.filter(
            is_active=True
        ).order_by("name")

        serializer = ServiceCategorySerializer(
            categories,
            many=True
        )

        return Response({
            "success": True,
            "message": "Service categories fetched successfully.",
            "count": categories.count(),
            "data": serializer.data
        }, status=status.HTTP_200_OK)


# ==========================================================
# API 03: CREATE CARE SERVICE
# For: Super Admin Panel
# CARETAKER ADMIN: Not Allowed
# CUSTOMER APP: Not Allowed
# ==========================================================

class CreateCareServiceAPIView(SuperAdminAPIView):

    def post(self, request):

        error = self.check_super_admin(request)
        if error:
            return error

        serializer = CareServiceSerializer(data=request.data)

        if serializer.is_valid():

            service = serializer.save(created_by=request.user)
            from apps.audit_logs.helpers import log_action
            log_action(request, "CREATE", "SERVICES", service,
                       "Care service created.")

            return Response({
                "success": True,
                "message": "Care service created successfully.",
                "data": CareServiceSerializer(service).data
            }, status=status.HTTP_201_CREATED)

        return Response({
            "success": False,
            "message": "Validation failed.",
            "errors": serializer.errors
        }, status=status.HTTP_400_BAD_REQUEST)


# ==========================================================
# API 04: LIST CARE SERVICES
# For: Customer Mobile App, Caretaker Mobile App
# CARETAKER ADMIN: Read Only
# SUPER ADMIN: Read Only
# ==========================================================

class CareServiceListAPIView(ServiceReadAPIView):

    def post(self, request):

        error = self.check_read_permission(request)
        if error:
            return error

        services = CareService.objects.filter(
            is_active=True,
            category__is_active=True
        ).select_related("category").order_by("name")

        serializer = CareServiceSerializer(
            services,
            many=True
        )

        return Response({
            "success": True,
            "message": "Services fetched successfully.",
            "count": services.count(),
            "data": serializer.data
        }, status=status.HTTP_200_OK)


# ==========================================================
# API 05: CARE SERVICE DETAIL
# For: Customer Mobile App, Caretaker Mobile App
# CARETAKER ADMIN: Read Only
# SUPER ADMIN: Read Only
# ==========================================================

class CareServiceDetailAPIView(ServiceReadAPIView):

    def post(self, request):

        error = self.check_read_permission(request)
        if error:
            return error

        service_id = read_id(request.data, "service_id")

        if not service_id:
            return Response({
                "success": False,
                "message": "Service ID is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        try:
            service = CareService.objects.select_related(
                "category"
            ).get(
                id=service_id,
                is_active=True,
                category__is_active=True
            )

        except CareService.DoesNotExist:
            return Response({
                "success": False,
                "message": "Service not found."
            }, status=status.HTTP_404_NOT_FOUND)

        return Response({
            "success": True,
            "message": "Service fetched successfully.",
            "data": CareServiceSerializer(service).data
        }, status=status.HTTP_200_OK)


# ==========================================================
# API 06: UPDATE CARE SERVICE
# For: Super Admin Panel
# CARETAKER ADMIN: Not Allowed
# CUSTOMER APP: Not Allowed
# ==========================================================

class UpdateCareServiceAPIView(SuperAdminAPIView):

    def post(self, request):

        error = self.check_super_admin(request)
        if error:
            return error

        service_id = read_id(request.data, "service_id")

        if not service_id:
            return Response({
                "success": False,
                "message": "Service ID is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        try:
            service = CareService.objects.get(
                id=service_id,
                is_active=True
            )

        except CareService.DoesNotExist:
            return Response({
                "success": False,
                "message": "Service not found."
            }, status=status.HTTP_404_NOT_FOUND)

        if not check_last_updated(request, service):
            return Response({
            "success": False,
            "message": "Someone else changed this record. Please open it again."
            }, status=status.HTTP_409_CONFLICT)

        data = request.data.copy()
        data.pop("service_id", None)

        serializer = CareServiceSerializer(
            service,
            data=data,
            partial=True
        )

        if serializer.is_valid():

            try:
                updated_service = serializer.save()
                from apps.audit_logs.helpers import log_action
                log_action(request, "UPDATE", "SERVICES", updated_service,
                           "Care service updated.")

                return Response({
                    "success": True,
                    "message": "Care service updated successfully.",
                    "data": CareServiceSerializer(updated_service).data
                }, status=status.HTTP_200_OK)

            except IntegrityError:
                return Response({
                    "success": False,
                    "message": "A service with this name already exists in this category."
                }, status=status.HTTP_400_BAD_REQUEST)

        return Response({
            "success": False,
            "message": "Validation failed.",
            "errors": serializer.errors
        }, status=status.HTTP_400_BAD_REQUEST)


# ==========================================================
# API 07: DEACTIVATE CARE SERVICE
# For: Super Admin Panel
# CARETAKER ADMIN: Not Allowed
# CUSTOMER APP: Not Allowed
# ==========================================================

class DeleteCareServiceAPIView(SuperAdminAPIView):

    def post(self, request):

        error = self.check_super_admin(request)
        if error:
            return error

        service_id = read_id(request.data, "service_id")

        if not service_id:
            return Response({
                "success": False,
                "message": "Service ID is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        try:
            service = CareService.objects.get(
                id=service_id,
                is_active=True
            )

        except CareService.DoesNotExist:
            return Response({
                "success": False,
                "message": "Service not found."
            }, status=status.HTTP_404_NOT_FOUND)

        service.is_active = False
        service.save(update_fields=["is_active", "updated_at"])
        from apps.audit_logs.helpers import log_action
        log_action(request, "DELETE", "SERVICES", service,
                   "Care service deactivated.")

        return Response({
            "success": True,
            "message": "Care service deactivated successfully."
        }, status=status.HTTP_200_OK)


# ==========================================================
# API 08: SERVICES BY CATEGORY
# For: Customer Mobile App, Caretaker Mobile App
# CARETAKER ADMIN: Read Only
# SUPER ADMIN: Read Only
# ==========================================================

class ServicesByCategoryAPIView(ServiceReadAPIView):

    def post(self, request):

        error = self.check_read_permission(request)
        if error:
            return error

        category_id = read_id(request.data, "category_id")

        if not category_id:
            return Response({
                "success": False,
                "message": "Category ID is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        try:
            category = ServiceCategory.objects.get(
                id=category_id,
                is_active=True
            )

        except ServiceCategory.DoesNotExist:
            return Response({
                "success": False,
                "message": "Service category not found."
            }, status=status.HTTP_404_NOT_FOUND)

        services = CareService.objects.filter(
            category=category,
            is_active=True
        ).order_by("name")

        return Response({
            "success": True,
            "message": "Category services fetched successfully.",
            "category": ServiceCategorySerializer(category).data,
            "count": services.count(),
            "data": CareServiceSerializer(
                services,
                many=True
            ).data
        }, status=status.HTTP_200_OK)
