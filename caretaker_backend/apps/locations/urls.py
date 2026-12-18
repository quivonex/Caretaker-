
from django.urls import path
from .views import (
    StateCreateAPIView, StateListAPIView, StateDetailAPIView,
    StateUpdateAPIView, StateDeleteAPIView,
    DistrictCreateAPIView, DistrictListAPIView, DistrictDetailAPIView,
    DistrictUpdateAPIView, DistrictDeleteAPIView,
    TalukaCreateAPIView, TalukaListAPIView, TalukaDetailAPIView,
    TalukaUpdateAPIView, TalukaDeleteAPIView,
    VillageCreateAPIView, VillageListAPIView, VillageDetailAPIView,
    VillageUpdateAPIView, VillageDeleteAPIView,
    PincodeLookupAPIView,
)

urlpatterns = [
    # State APIs
    path("state/create/", StateCreateAPIView.as_view()),
    path("state/list/", StateListAPIView.as_view()),
    path("state/detail/", StateDetailAPIView.as_view()),
    path("state/update/", StateUpdateAPIView.as_view()),
    path("state/delete/", StateDeleteAPIView.as_view()),

    # District APIs
    path("district/create/", DistrictCreateAPIView.as_view()),
    path("district/list/", DistrictListAPIView.as_view()),
    path("district/detail/", DistrictDetailAPIView.as_view()),
    path("district/update/", DistrictUpdateAPIView.as_view()),
    path("district/delete/", DistrictDeleteAPIView.as_view()),

    # Taluka APIs
    path("taluka/create/", TalukaCreateAPIView.as_view()),
    path("taluka/list/", TalukaListAPIView.as_view()),
    path("taluka/detail/", TalukaDetailAPIView.as_view()),
    path("taluka/update/", TalukaUpdateAPIView.as_view()),
    path("taluka/delete/", TalukaDeleteAPIView.as_view()),

    # Village APIs
    path("village/create/", VillageCreateAPIView.as_view()),
    path("village/list/", VillageListAPIView.as_view()),
    path("village/detail/", VillageDetailAPIView.as_view()),
    path("village/update/", VillageUpdateAPIView.as_view()),
    path("village/delete/", VillageDeleteAPIView.as_view()),
    path("pincode/lookup/", PincodeLookupAPIView.as_view()),
]
