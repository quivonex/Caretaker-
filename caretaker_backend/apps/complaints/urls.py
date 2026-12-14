from django.urls import path

from .views import (
    CreateComplaintAPIView,
    MyComplaintsAPIView,
    AllComplaintsAPIView,
    ComplaintDetailAPIView,
    AssignComplaintAPIView,
    UpdateComplaintStatusAPIView,
    UpdateComplaintAPIView,
    DeleteComplaintAPIView,
    FilterComplaintsByStatusAPIView,
    FilterComplaintsByPriorityAPIView,
)

urlpatterns = [
    path("create/", CreateComplaintAPIView.as_view()),
    path("my-list/", MyComplaintsAPIView.as_view()),
    path("all-list/", AllComplaintsAPIView.as_view()),
    path("detail/", ComplaintDetailAPIView.as_view()),
    path("assign/", AssignComplaintAPIView.as_view()),
    path("update-status/", UpdateComplaintStatusAPIView.as_view()),
    path("update/", UpdateComplaintAPIView.as_view()),
    path("delete/", DeleteComplaintAPIView.as_view()),
    path("filter-status/", FilterComplaintsByStatusAPIView.as_view()),
    path("filter-priority/", FilterComplaintsByPriorityAPIView.as_view()),
]