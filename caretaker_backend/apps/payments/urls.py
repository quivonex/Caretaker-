from django.urls import path

from .overview import PaymentsOverviewAPIView

from .views import (
    CreatePaymentAPIView,
    MyPaymentsAPIView,
    AllPaymentsAPIView,
    PaymentDetailAPIView,
    VerifyPaymentAPIView,
    RefundPaymentAPIView,
    UpdatePaymentAPIView,
    DeletePaymentAPIView,
    FilterPaymentsByStatusAPIView,
    FilterPaymentsByDateAPIView,
)
from .razorpay_views import (
    RazorpayCreateOrderAPIView,
    RazorpayVerifyAPIView,
    RazorpayWebhookAPIView,
)

urlpatterns = [
    path("create/", CreatePaymentAPIView.as_view()),
    path("overview/", PaymentsOverviewAPIView.as_view()),
    path("my-list/", MyPaymentsAPIView.as_view()),
    path("all-list/", AllPaymentsAPIView.as_view()),
    path("detail/", PaymentDetailAPIView.as_view()),
    path("verify/", VerifyPaymentAPIView.as_view()),
    path("refund/", RefundPaymentAPIView.as_view()),
    path("update/", UpdatePaymentAPIView.as_view()),
    path("delete/", DeletePaymentAPIView.as_view()),
    path("filter-status/", FilterPaymentsByStatusAPIView.as_view()),
    path("filter-date/", FilterPaymentsByDateAPIView.as_view()),

    # Razorpay online payment
    path("razorpay/create-order/", RazorpayCreateOrderAPIView.as_view()),
    path("razorpay/verify/", RazorpayVerifyAPIView.as_view()),
    path("razorpay/webhook/", RazorpayWebhookAPIView.as_view()),
]