from django.urls import path

from .views import (
    GenerateReportAPIView,
    AllReportsAPIView,
    MyReportsAPIView,
    ReportDetailAPIView,
    UpdateReportAPIView,
    DeleteReportAPIView,
    FilterReportsByTypeAPIView,
    FilterReportsByDateAPIView,
    ReportsDashboardAPIView,
    RegenerateReportAPIView,
)

urlpatterns = [
    path("generate/", GenerateReportAPIView.as_view()),
    path("all-list/", AllReportsAPIView.as_view()),
    path("my-list/", MyReportsAPIView.as_view()),
    path("detail/", ReportDetailAPIView.as_view()),
    path("update/", UpdateReportAPIView.as_view()),
    path("delete/", DeleteReportAPIView.as_view()),
    path("filter-type/", FilterReportsByTypeAPIView.as_view()),
    path("filter-date/", FilterReportsByDateAPIView.as_view()),
    path("dashboard/", ReportsDashboardAPIView.as_view()),
    path("regenerate/", RegenerateReportAPIView.as_view()),
]