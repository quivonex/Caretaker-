from django.urls import path

from .views import (
    CreateAuditLogAPIView,
    AllAuditLogsAPIView,
    MyAuditLogsAPIView,
    AuditLogDetailAPIView,
    FilterAuditLogsByModuleAPIView,
    FilterAuditLogsByActionAPIView,
    FilterAuditLogsByDateAPIView,
    FilterAuditLogsByUserAPIView,
    AuditLogsDashboardAPIView,
    SearchAuditLogsAPIView,
)

urlpatterns = [
    path("create/", CreateAuditLogAPIView.as_view()),
    path("all-list/", AllAuditLogsAPIView.as_view()),
    path("my-list/", MyAuditLogsAPIView.as_view()),
    path("detail/", AuditLogDetailAPIView.as_view()),
    path("filter-module/", FilterAuditLogsByModuleAPIView.as_view()),
    path("filter-action/", FilterAuditLogsByActionAPIView.as_view()),
    path("filter-date/", FilterAuditLogsByDateAPIView.as_view()),
    path("filter-user/", FilterAuditLogsByUserAPIView.as_view()),
    path("dashboard/", AuditLogsDashboardAPIView.as_view()),
    path("search/", SearchAuditLogsAPIView.as_view()),
]