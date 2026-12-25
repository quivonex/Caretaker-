from django.db import transaction

from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework import status
from rest_framework.permissions import IsAuthenticated

from .models import Patient
from .serializers import PatientSerializer


from apps.common.params import read_id
# ==========================================================
# CUSTOMER PERMISSION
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
# API 01: ADD PATIENT
# For: Customer Mobile App
# CARETAKER ADMIN: Not Allowed
# SUPER ADMIN: Not Allowed
# ==========================================================

class AddPatientAPIView(CustomerOnlyAPIView):

    def post(self, request):

        error = self.check_customer(request)
        if error:
            return error

        serializer = PatientSerializer(data=request.data)

        if serializer.is_valid():

            with transaction.atomic():

                is_first = not Patient.objects.filter(
                    customer=request.user,
                    is_active=True
                ).exists()

                make_primary = (
                    serializer.validated_data.get("is_primary", False)
                    or is_first
                )

                if make_primary:
                    Patient.objects.filter(
                        customer=request.user
                    ).update(is_primary=False)

                patient = serializer.save(
                    customer=request.user,
                    is_primary=make_primary
                )

            return Response({
                "success": True,
                "message": "Patient added successfully.",
                "data": PatientSerializer(patient).data
            }, status=status.HTTP_201_CREATED)

        return Response({
            "success": False,
            "message": "Validation failed.",
            "errors": serializer.errors
        }, status=status.HTTP_400_BAD_REQUEST)


# ==========================================================
# API 02: LIST PATIENTS
# For: Customer Mobile App
# CARETAKER ADMIN: Not Allowed
# SUPER ADMIN: Not Allowed
# ==========================================================

class PatientListAPIView(CustomerOnlyAPIView):

    def post(self, request):

        error = self.check_customer(request)
        if error:
            return error

        patients = Patient.objects.filter(
            customer=request.user,
            is_active=True
        ).order_by("-is_primary", "-created_at")

        serializer = PatientSerializer(patients, many=True)

        return Response({
            "success": True,
            "message": "Patients fetched successfully.",
            "count": patients.count(),
            "data": serializer.data
        }, status=status.HTTP_200_OK)


# ==========================================================
# API 03: PATIENT DETAIL
# For: Customer Mobile App
# CARETAKER ADMIN: Not Allowed
# SUPER ADMIN: Not Allowed
# ==========================================================

class PatientDetailAPIView(CustomerOnlyAPIView):

    def post(self, request):

        error = self.check_customer(request)
        if error:
            return error

        patient_id = read_id(request.data, "patient_id")

        if not patient_id:
            return Response({
                "success": False,
                "message": "Patient ID is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        try:
            patient = Patient.objects.get(
                id=patient_id,
                customer=request.user,
                is_active=True
            )

        except Patient.DoesNotExist:
            return Response({
                "success": False,
                "message": "Patient not found."
            }, status=status.HTTP_404_NOT_FOUND)

        return Response({
            "success": True,
            "message": "Patient fetched successfully.",
            "data": PatientSerializer(patient).data
        }, status=status.HTTP_200_OK)


# ==========================================================
# API 04: UPDATE PATIENT
# For: Customer Mobile App
# CARETAKER ADMIN: Not Allowed
# SUPER ADMIN: Not Allowed
# ==========================================================

class UpdatePatientAPIView(CustomerOnlyAPIView):

    def post(self, request):

        error = self.check_customer(request)
        if error:
            return error

        patient_id = read_id(request.data, "patient_id")

        if not patient_id:
            return Response({
                "success": False,
                "message": "Patient ID is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        try:
            patient = Patient.objects.get(
                id=patient_id,
                customer=request.user,
                is_active=True
            )

        except Patient.DoesNotExist:
            return Response({
                "success": False,
                "message": "Patient not found."
            }, status=status.HTTP_404_NOT_FOUND)

        data = request.data.copy()
        data.pop("patient_id", None)

        serializer = PatientSerializer(
            patient,
            data=data,
            partial=True
        )

        if serializer.is_valid():

            with transaction.atomic():

                make_primary = serializer.validated_data.get(
                    "is_primary",
                    patient.is_primary
                )

                if make_primary:
                    Patient.objects.filter(
                        customer=request.user
                    ).exclude(id=patient.id).update(is_primary=False)

                updated_patient = serializer.save()

            return Response({
                "success": True,
                "message": "Patient updated successfully.",
                "data": PatientSerializer(updated_patient).data
            }, status=status.HTTP_200_OK)

        return Response({
            "success": False,
            "message": "Validation failed.",
            "errors": serializer.errors
        }, status=status.HTTP_400_BAD_REQUEST)


# ==========================================================
# API 05: DELETE PATIENT (SOFT DELETE)
# For: Customer Mobile App
# CARETAKER ADMIN: Not Allowed
# SUPER ADMIN: Not Allowed
# ==========================================================

class DeletePatientAPIView(CustomerOnlyAPIView):

    def post(self, request):

        error = self.check_customer(request)
        if error:
            return error

        patient_id = read_id(request.data, "patient_id")

        if not patient_id:
            return Response({
                "success": False,
                "message": "Patient ID is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        try:
            patient = Patient.objects.get(
                id=patient_id,
                customer=request.user,
                is_active=True
            )

        except Patient.DoesNotExist:
            return Response({
                "success": False,
                "message": "Patient not found."
            }, status=status.HTTP_404_NOT_FOUND)

        from apps.care_requests.models import CareRequest
        if CareRequest.objects.filter(
            patient=patient,
            status__in=["PENDING", "REVIEWING", "APPROVED",
                        "ASSIGNED", "IN_PROGRESS"],
        ).exists():
            return Response({
                "success": False,
                "message": "This patient has an open booking."
            }, status=status.HTTP_400_BAD_REQUEST)

        was_primary = patient.is_primary

        patient.is_active = False
        patient.is_primary = False
        patient.save(update_fields=[
            "is_active",
            "is_primary",
            "updated_at"
        ])

        if was_primary:
            next_patient = Patient.objects.filter(
                customer=request.user,
                is_active=True
            ).order_by("-created_at").first()

            if next_patient:
                next_patient.is_primary = True
                next_patient.save(update_fields=[
                    "is_primary",
                    "updated_at"
                ])

        return Response({
            "success": True,
            "message": "Patient deactivated successfully."
        }, status=status.HTTP_200_OK)


# ==========================================================
# API 06: SET PRIMARY PATIENT
# For: Customer Mobile App
# CARETAKER ADMIN: Not Allowed
# SUPER ADMIN: Not Allowed
# ==========================================================

class SetPrimaryPatientAPIView(CustomerOnlyAPIView):

    def post(self, request):

        error = self.check_customer(request)
        if error:
            return error

        patient_id = read_id(request.data, "patient_id")

        if not patient_id:
            return Response({
                "success": False,
                "message": "Patient ID is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        try:
            patient = Patient.objects.get(
                id=patient_id,
                customer=request.user,
                is_active=True
            )

        except Patient.DoesNotExist:
            return Response({
                "success": False,
                "message": "Patient not found."
            }, status=status.HTTP_404_NOT_FOUND)

        with transaction.atomic():

            Patient.objects.filter(
                customer=request.user
            ).update(is_primary=False)

            patient.is_primary = True
            patient.save(update_fields=[
                "is_primary",
                "updated_at"
            ])

        return Response({
            "success": True,
            "message": "Primary patient updated successfully.",
            "data": PatientSerializer(patient).data
        }, status=status.HTTP_200_OK)


# ==========================================================
# API 07: GET PRIMARY PATIENT
# For: Customer Mobile App
# CARETAKER ADMIN: Not Allowed
# SUPER ADMIN: Not Allowed
# ==========================================================

class PrimaryPatientAPIView(CustomerOnlyAPIView):

    def post(self, request):

        error = self.check_customer(request)
        if error:
            return error

        patient = Patient.objects.filter(
            customer=request.user,
            is_active=True,
            is_primary=True
        ).first()

        if not patient:
            return Response({
                "success": False,
                "message": "Primary patient not found."
            }, status=status.HTTP_404_NOT_FOUND)

        return Response({
            "success": True,
            "message": "Primary patient fetched successfully.",
            "data": PatientSerializer(patient).data
        }, status=status.HTTP_200_OK)
