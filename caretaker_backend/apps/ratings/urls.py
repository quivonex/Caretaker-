from django.urls import path

from .views import (
    CreateRatingAPIView,
    MyRatingsAPIView,
    AllRatingsAPIView,
    RatingDetailAPIView,
    UpdateRatingAPIView,
    DeleteRatingAPIView,
    ApproveRatingAPIView,
    RejectRatingAPIView,
    CaretakerRatingsAPIView,
    CaretakerRatingSummaryAPIView,
)

urlpatterns = [
    path("create/", CreateRatingAPIView.as_view()),
    path("my-list/", MyRatingsAPIView.as_view()),
    path("all-list/", AllRatingsAPIView.as_view()),
    path("detail/", RatingDetailAPIView.as_view()),
    path("update/", UpdateRatingAPIView.as_view()),
    path("delete/", DeleteRatingAPIView.as_view()),
    path("approve/", ApproveRatingAPIView.as_view()),
    path("reject/", RejectRatingAPIView.as_view()),
    path("caretaker-list/", CaretakerRatingsAPIView.as_view()),
    path("caretaker-summary/", CaretakerRatingSummaryAPIView.as_view()),
]