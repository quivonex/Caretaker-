
from django.urls import path

from .views import (
    AdminAcceptCareRequestAPIView,
    CustomerResponseAPIView,
    AdminRejectCareRequestAPIView,
    ChangeCareRequestAdminAPIView,
    CreateCareRequestAPIView,
    MyCareRequestsAPIView,
    CareRequestDetailAPIView,
    AllCareRequestsAPIView,
    UpdateCareRequestAPIView,
    CancelCareRequestAPIView,
    UpdateCareRequestStatusAPIView,
    FilterCareRequestsByStatusAPIView,
    FilterCareRequestsByDateAPIView,
    SearchCareRequestsAPIView,
)

urlpatterns = [
    path("create/", CreateCareRequestAPIView.as_view()),
    path("my-list/", MyCareRequestsAPIView.as_view()),
    path("detail/", CareRequestDetailAPIView.as_view()),
    path("all-list/", AllCareRequestsAPIView.as_view()),
    path("update/", UpdateCareRequestAPIView.as_view()),
    path("cancel/", CancelCareRequestAPIView.as_view()),
    path("update-status/", UpdateCareRequestStatusAPIView.as_view()),
    path("filter-status/", FilterCareRequestsByStatusAPIView.as_view()),
    path("filter-date/", FilterCareRequestsByDateAPIView.as_view()),
    path("search/", SearchCareRequestsAPIView.as_view()),
    path("admin-accept/", AdminAcceptCareRequestAPIView.as_view()),
    path("admin-reject/", AdminRejectCareRequestAPIView.as_view()),
    path("change-admin/", ChangeCareRequestAdminAPIView.as_view()),
    path("customer-response/", CustomerResponseAPIView.as_view()),
]
