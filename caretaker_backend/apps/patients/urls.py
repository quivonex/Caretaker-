from django.urls import path

from .views import (
    AddPatientAPIView,
    PatientListAPIView,
    PatientDetailAPIView,
    UpdatePatientAPIView,
    DeletePatientAPIView,
    SetPrimaryPatientAPIView,
    PrimaryPatientAPIView,
)


urlpatterns = [

    # API 01: Add Patient - Customer Mobile App
    path("add/", AddPatientAPIView.as_view(), name="patient-add"),

    # API 02: List Patients - Customer Mobile App
    path("list/", PatientListAPIView.as_view(), name="patient-list"),

    # API 03: Patient Detail - Customer Mobile App
    path("detail/", PatientDetailAPIView.as_view(), name="patient-detail"),

    # API 04: Update Patient - Customer Mobile App
    path("update/", UpdatePatientAPIView.as_view(), name="patient-update"),

    # API 05: Delete Patient - Customer Mobile App
    path("delete/", DeletePatientAPIView.as_view(), name="patient-delete"),

    # API 06: Set Primary Patient - Customer Mobile App
    path(
        "set-primary/",
        SetPrimaryPatientAPIView.as_view(),
        name="patient-set-primary"
    ),

    # API 07: Get Primary Patient - Customer Mobile App
    path(
        "primary/",
        PrimaryPatientAPIView.as_view(),
        name="patient-primary"
    ),
]