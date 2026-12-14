from django.urls import path

from .views import (
    CreateSubscriptionPlanAPIView,
    SubscriptionPlanListAPIView,
    UpdateSubscriptionPlanAPIView,
    DeleteSubscriptionPlanAPIView,
    CreateCustomerSubscriptionAPIView,
    MySubscriptionsAPIView,
    AllSubscriptionsAPIView,
    SubscriptionDetailAPIView,
    CancelSubscriptionAPIView,
    FilterSubscriptionsByStatusAPIView,
)

urlpatterns = [
    path("plans/create/", CreateSubscriptionPlanAPIView.as_view()),
    path("plans/list/", SubscriptionPlanListAPIView.as_view()),
    path("plans/update/", UpdateSubscriptionPlanAPIView.as_view()),
    path("plans/delete/", DeleteSubscriptionPlanAPIView.as_view()),

    path("subscribe/", CreateCustomerSubscriptionAPIView.as_view()),
    path("my-list/", MySubscriptionsAPIView.as_view()),
    path("all-list/", AllSubscriptionsAPIView.as_view()),
    path("detail/", SubscriptionDetailAPIView.as_view()),
    path("cancel/", CancelSubscriptionAPIView.as_view()),
    path("filter-status/", FilterSubscriptionsByStatusAPIView.as_view()),
]