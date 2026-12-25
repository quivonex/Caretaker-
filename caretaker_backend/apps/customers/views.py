from django.db import transaction
from django.db.models.deletion import ProtectedError

from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework import status
from rest_framework.permissions import IsAuthenticated

from .models import CustomerAddress
from .serializers import CustomerAddressSerializer


from apps.common.params import read_id
# ==========================================================
# CUSTOMER APP PERMISSION
# For: Customer Mobile App
# CARETAKER ADMIN: Not Allowed
# SUPER ADMIN: Not Allowed
# ==========================================================

class CustomerOnlyAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def check_customer(self, request):

        if request.user.role != "CUSTOMER":
            return Response({
                "success": False,
                "message": "Only customers can access this API."
            }, status=status.HTTP_403_FORBIDDEN)

        return None


# ==========================================================
# API 01: ADD CUSTOMER ADDRESS
# For: Customer Mobile App
# CARETAKER ADMIN: Not Allowed
# SUPER ADMIN: Not Allowed
# ==========================================================

class AddCustomerAddressAPIView(CustomerOnlyAPIView):

    def post(self, request):

        permission_error = self.check_customer(request)

        if permission_error:
            return permission_error

        serializer = CustomerAddressSerializer(data=request.data)

        if serializer.is_valid():

            with transaction.atomic():

                is_first_address = not CustomerAddress.objects.filter(
                    customer=request.user
                ).exists()

                make_default = (
                    serializer.validated_data.get("is_default", False)
                    or is_first_address
                )

                if make_default:
                    CustomerAddress.objects.filter(
                        customer=request.user
                    ).update(is_default=False)

                address = serializer.save(
                    customer=request.user,
                    is_default=make_default
                )

            return Response({
                "success": True,
                "message": "Address added successfully.",
                "data": CustomerAddressSerializer(address).data
            }, status=status.HTTP_201_CREATED)

        return Response({
            "success": False,
            "message": "Validation failed.",
            "errors": serializer.errors
        }, status=status.HTTP_400_BAD_REQUEST)


# ==========================================================
# API 02: LIST CUSTOMER ADDRESSES
# For: Customer Mobile App
# CARETAKER ADMIN: Not Allowed
# SUPER ADMIN: Not Allowed
# ==========================================================

class CustomerAddressListAPIView(CustomerOnlyAPIView):

    def post(self, request):

        permission_error = self.check_customer(request)

        if permission_error:
            return permission_error

        addresses = CustomerAddress.objects.filter(
            customer=request.user
        ).order_by("-is_default", "-created_at")

        serializer = CustomerAddressSerializer(
            addresses,
            many=True
        )

        return Response({
            "success": True,
            "message": "Addresses fetched successfully.",
            "count": addresses.count(),
            "data": serializer.data
        }, status=status.HTTP_200_OK)


# ==========================================================
# API 03: CUSTOMER ADDRESS DETAIL
# For: Customer Mobile App
# CARETAKER ADMIN: Not Allowed
# SUPER ADMIN: Not Allowed
# ==========================================================

class CustomerAddressDetailAPIView(CustomerOnlyAPIView):

    def post(self, request):

        permission_error = self.check_customer(request)

        if permission_error:
            return permission_error

        address_id = read_id(request.data, "address_id")

        if not address_id:
            return Response({
                "success": False,
                "message": "Address ID is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        try:
            address = CustomerAddress.objects.get(
                id=address_id,
                customer=request.user
            )

        except CustomerAddress.DoesNotExist:
            return Response({
                "success": False,
                "message": "Address not found."
            }, status=status.HTTP_404_NOT_FOUND)

        serializer = CustomerAddressSerializer(address)

        return Response({
            "success": True,
            "message": "Address fetched successfully.",
            "data": serializer.data
        }, status=status.HTTP_200_OK)


# ==========================================================
# API 04: UPDATE CUSTOMER ADDRESS
# For: Customer Mobile App
# CARETAKER ADMIN: Not Allowed
# SUPER ADMIN: Not Allowed
# ==========================================================

class UpdateCustomerAddressAPIView(CustomerOnlyAPIView):

    def post(self, request):

        permission_error = self.check_customer(request)

        if permission_error:
            return permission_error

        address_id = read_id(request.data, "address_id")

        if not address_id:
            return Response({
                "success": False,
                "message": "Address ID is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        try:
            address = CustomerAddress.objects.get(
                id=address_id,
                customer=request.user
            )

        except CustomerAddress.DoesNotExist:
            return Response({
                "success": False,
                "message": "Address not found."
            }, status=status.HTTP_404_NOT_FOUND)

        data = request.data.copy()
        data.pop("address_id", None)

        serializer = CustomerAddressSerializer(
            address,
            data=data,
            partial=True
        )

        if serializer.is_valid():

            with transaction.atomic():

                make_default = serializer.validated_data.get(
                    "is_default",
                    address.is_default
                )

                if make_default:
                    CustomerAddress.objects.filter(
                        customer=request.user
                    ).exclude(id=address.id).update(is_default=False)

                updated_address = serializer.save()

            return Response({
                "success": True,
                "message": "Address updated successfully.",
                "data": CustomerAddressSerializer(updated_address).data
            }, status=status.HTTP_200_OK)

        return Response({
            "success": False,
            "message": "Validation failed.",
            "errors": serializer.errors
        }, status=status.HTTP_400_BAD_REQUEST)


# ==========================================================
# API 05: DELETE CUSTOMER ADDRESS
# For: Customer Mobile App
# CARETAKER ADMIN: Not Allowed
# SUPER ADMIN: Not Allowed
# ==========================================================

class DeleteCustomerAddressAPIView(CustomerOnlyAPIView):

    def post(self, request):

        permission_error = self.check_customer(request)

        if permission_error:
            return permission_error

        address_id = read_id(request.data, "address_id")

        if not address_id:
            return Response({
                "success": False,
                "message": "Address ID is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        try:
            address = CustomerAddress.objects.get(
                id=address_id,
                customer=request.user
            )

        except CustomerAddress.DoesNotExist:
            return Response({
                "success": False,
                "message": "Address not found."
            }, status=status.HTTP_404_NOT_FOUND)

        try:
            address.delete()
        except ProtectedError:
            return Response({
                "success": False,
                "message": "This address is used in a booking and cannot be deleted."
            }, status=status.HTTP_400_BAD_REQUEST)

        return Response({
            "success": True,
            "message": "Address deleted successfully."
        }, status=status.HTTP_200_OK)


# ==========================================================
# API 06: SET DEFAULT CUSTOMER ADDRESS
# For: Customer Mobile App
# CARETAKER ADMIN: Not Allowed
# SUPER ADMIN: Not Allowed
# ==========================================================

class SetDefaultCustomerAddressAPIView(CustomerOnlyAPIView):

    def post(self, request):

        permission_error = self.check_customer(request)

        if permission_error:
            return permission_error

        address_id = read_id(request.data, "address_id")

        if not address_id:
            return Response({
                "success": False,
                "message": "Address ID is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        try:
            address = CustomerAddress.objects.get(
                id=address_id,
                customer=request.user
            )

        except CustomerAddress.DoesNotExist:
            return Response({
                "success": False,
                "message": "Address not found."
            }, status=status.HTTP_404_NOT_FOUND)

        with transaction.atomic():

            CustomerAddress.objects.filter(
                customer=request.user
            ).update(is_default=False)

            address.is_default = True
            address.save(update_fields=["is_default", "updated_at"])

        return Response({
            "success": True,
            "message": "Default address updated successfully.",
            "data": CustomerAddressSerializer(address).data
        }, status=status.HTTP_200_OK)
