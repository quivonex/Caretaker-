
from django.urls import path

from .views import (
    TeamAttendanceAPIView,
    AssignmentAttendanceAPIView,
    MarkAttendanceDayAPIView,
    CheckInAPIView,
    CheckOutAPIView,
    MyAttendanceAPIView,
    AllAttendanceAPIView,
    AttendanceDetailAPIView,
    UpdateAttendanceAPIView,
    DeleteAttendanceAPIView,
    FilterAttendanceByDateAPIView,
    MonthlyAttendanceAPIView,
    FilterAttendanceByCaretakerAPIView,
)

urlpatterns = [
    path("check-in/", CheckInAPIView.as_view()),
    path("team/", TeamAttendanceAPIView.as_view()),
    path("by-assignment/", AssignmentAttendanceAPIView.as_view()),
    path("mark-day/", MarkAttendanceDayAPIView.as_view()),
    path("check-out/", CheckOutAPIView.as_view()),
    path("my-list/", MyAttendanceAPIView.as_view()),
    path("all-list/", AllAttendanceAPIView.as_view()),
    path("detail/", AttendanceDetailAPIView.as_view()),
    path("update/", UpdateAttendanceAPIView.as_view()),
    path("delete/", DeleteAttendanceAPIView.as_view()),
    path("filter-date/", FilterAttendanceByDateAPIView.as_view()),
    path("monthly/", MonthlyAttendanceAPIView.as_view()),
    path("filter-caretaker/", FilterAttendanceByCaretakerAPIView.as_view()),
]
