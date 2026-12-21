from django.urls import path

from .views import (
    TeamAssignmentsAPIView,
    CaretakerCandidatesAPIView,
    UpdateWorkStatusAPIView,
    CustomerAssignmentsAPIView,
    CreateAssignmentAPIView,
    AllAssignmentsAPIView,
    AssignmentDetailAPIView,
    UpdateAssignmentAPIView,
    DeleteAssignmentAPIView,
    MyAssignmentsAPIView,
    AcceptAssignmentAPIView,
    RejectAssignmentAPIView,
    FilterAssignmentByCaretakerAPIView,
    FilterAssignmentByStatusAPIView,
)

urlpatterns = [
    path("create/", CreateAssignmentAPIView.as_view()),
    path("caretaker-candidates/", CaretakerCandidatesAPIView.as_view()),
    path("all-list/", AllAssignmentsAPIView.as_view()),
    path("detail/", AssignmentDetailAPIView.as_view()),
    path("update/", UpdateAssignmentAPIView.as_view()),
    path("delete/", DeleteAssignmentAPIView.as_view()),
    path("my-list/", MyAssignmentsAPIView.as_view()),
    path("customer-list/", CustomerAssignmentsAPIView.as_view()),
    path("update-work-status/", UpdateWorkStatusAPIView.as_view()),
    path("team/", TeamAssignmentsAPIView.as_view()),
    path("accept/", AcceptAssignmentAPIView.as_view()),
    path("reject/", RejectAssignmentAPIView.as_view()),
    path("filter-caretaker/", FilterAssignmentByCaretakerAPIView.as_view()),
    path("filter-status/", FilterAssignmentByStatusAPIView.as_view()),
]