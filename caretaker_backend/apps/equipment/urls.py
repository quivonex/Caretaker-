from django.urls import path

from .views import (
    AllEquipmentRequestsAPIView,
    CancelEquipmentRequestAPIView,
    CreateEquipmentRequestAPIView,
    EquipmentRequestDetailAPIView,
    MyEquipmentRequestsAPIView,
    UpdateEquipmentRequestStatusAPIView,
)

urlpatterns = [
    path("create/", CreateEquipmentRequestAPIView.as_view()),
    path("my-list/", MyEquipmentRequestsAPIView.as_view()),
    path("all-list/", AllEquipmentRequestsAPIView.as_view()),
    path("detail/", EquipmentRequestDetailAPIView.as_view()),
    path("cancel/", CancelEquipmentRequestAPIView.as_view()),
    path("update-status/", UpdateEquipmentRequestStatusAPIView.as_view()),
]
