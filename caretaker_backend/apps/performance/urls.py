from django.urls import path

from .views import (
    GeneratePerformanceAPIView,
    MyPerformanceAPIView,
    AllPerformanceAPIView,
    PerformanceDetailAPIView,
    UpdatePerformanceAPIView,
    DeletePerformanceAPIView,
    FilterPerformanceByStatusAPIView,
    FilterPerformanceByDateAPIView,
    CaretakerPerformanceAPIView,
    PerformanceDashboardAPIView,
)

urlpatterns = [
    path("generate/", GeneratePerformanceAPIView.as_view()),
    path("my-list/", MyPerformanceAPIView.as_view()),
    path("all-list/", AllPerformanceAPIView.as_view()),
    path("detail/", PerformanceDetailAPIView.as_view()),
    path("update/", UpdatePerformanceAPIView.as_view()),
    path("delete/", DeletePerformanceAPIView.as_view()),
    path("filter-status/", FilterPerformanceByStatusAPIView.as_view()),
    path("filter-date/", FilterPerformanceByDateAPIView.as_view()),
    path("caretaker-list/", CaretakerPerformanceAPIView.as_view()),
    path("dashboard/", PerformanceDashboardAPIView.as_view()),
]