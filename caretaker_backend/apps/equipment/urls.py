from django.urls import path

from .views import (
    CreateEquipmentItemAPIView,
    DeleteEquipmentItemAPIView,
    EquipmentItemListAPIView,
    UpdateEquipmentItemAPIView,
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
    path("items/list/", EquipmentItemListAPIView.as_view()),
    path("items/create/", CreateEquipmentItemAPIView.as_view()),
    path("items/update/", UpdateEquipmentItemAPIView.as_view()),
    path("items/delete/", DeleteEquipmentItemAPIView.as_view()),
]
