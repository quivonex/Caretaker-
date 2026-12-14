
from django.urls import path

from .views import (
    CreateAvailabilityAPIView,
    MyAvailabilityAPIView,
    AllAvailabilityAPIView,
    UpdateAvailabilityAPIView,
    DeleteAvailabilityAPIView,
    ChangeAvailabilityStatusAPIView,
    FilterAvailabilityByCaretakerAPIView,
    FilterAvailabilityByDayAPIView,
)

urlpatterns = [
    path("create/", CreateAvailabilityAPIView.as_view()),
    path("my-list/", MyAvailabilityAPIView.as_view()),
    path("all-list/", AllAvailabilityAPIView.as_view()),
    path("update/", UpdateAvailabilityAPIView.as_view()),
    path("delete/", DeleteAvailabilityAPIView.as_view()),
    path("change-status/", ChangeAvailabilityStatusAPIView.as_view()),
    path("filter-caretaker/", FilterAvailabilityByCaretakerAPIView.as_view()),
    path("filter-day/", FilterAvailabilityByDayAPIView.as_view()),
]
