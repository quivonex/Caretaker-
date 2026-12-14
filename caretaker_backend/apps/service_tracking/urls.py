from django.urls import path

from .views import (
    StartServiceAPIView,
    MyServiceTrackingAPIView,
    AllServiceTrackingAPIView,
    ServiceTrackingDetailAPIView,
    UpdateServiceTrackingAPIView,
    CompleteServiceAPIView,
    CancelServiceTrackingAPIView,
    FilterServiceTrackingByStatusAPIView,
    FilterServiceTrackingByDateAPIView,
    DeleteServiceTrackingAPIView,
)

urlpatterns = [
    path("start/", StartServiceAPIView.as_view()),
    path("my-list/", MyServiceTrackingAPIView.as_view()),
    path("all-list/", AllServiceTrackingAPIView.as_view()),
    path("detail/", ServiceTrackingDetailAPIView.as_view()),
    path("update/", UpdateServiceTrackingAPIView.as_view()),
    path("complete/", CompleteServiceAPIView.as_view()),
    path("cancel/", CancelServiceTrackingAPIView.as_view()),
    path("filter-status/", FilterServiceTrackingByStatusAPIView.as_view()),
    path("filter-date/", FilterServiceTrackingByDateAPIView.as_view()),
    path("delete/", DeleteServiceTrackingAPIView.as_view()),
]