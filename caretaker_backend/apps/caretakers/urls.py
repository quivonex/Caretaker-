
from django.urls import path

from .team import MyTeamAPIView, SendCaretakerRegistrationOTPAPIView
from .payouts import (
    AllPayoutsAPIView,
    CreatePayoutAPIView,
    MyPayoutsAPIView,
    UpdatePayoutAPIView,
)
from .views import (
    CreateCaretakerAPIView,
    CreateCaretakerAccountAPIView,
    CaretakerListAPIView,
    CaretakerDetailAPIView,
    UpdateCaretakerAPIView,
    DeleteCaretakerAPIView,
    MyCaretakerProfileAPIView,
    UpdateMyCaretakerProfileAPIView,
    CaretakerSearchAPIView,
    CaretakerLocationFilterAPIView,
    CaretakerVerificationAPIView,
)

urlpatterns = [
    path("create/", CreateCaretakerAPIView.as_view()),
    path("create-account/", CreateCaretakerAccountAPIView.as_view()),
    path("list/", CaretakerListAPIView.as_view()),
    path("detail/", CaretakerDetailAPIView.as_view()),
    path("update/", UpdateCaretakerAPIView.as_view()),
    path("delete/", DeleteCaretakerAPIView.as_view()),
    path("my-profile/", MyCaretakerProfileAPIView.as_view()),
    path("my-profile/update/", UpdateMyCaretakerProfileAPIView.as_view()),
    path("search/", CaretakerSearchAPIView.as_view()),
    path("filter-location/", CaretakerLocationFilterAPIView.as_view()),
    path("verification/", CaretakerVerificationAPIView.as_view()),
    path("team/", MyTeamAPIView.as_view()),
    path("registration/send-otp/", SendCaretakerRegistrationOTPAPIView.as_view()),
    path("payouts/my/", MyPayoutsAPIView.as_view()),
    path("payouts/all/", AllPayoutsAPIView.as_view()),
    path("payouts/create/", CreatePayoutAPIView.as_view()),
    path("payouts/update/", UpdatePayoutAPIView.as_view()),
]
