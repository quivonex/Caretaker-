from django.urls import path

from .overview import PaymentsOverviewAPIView

from .views import (
    CreatePaymentAPIView,
    MyPaymentsAPIView,
    AllPaymentsAPIView,
    PaymentDetailAPIView,
    VerifyPaymentAPIView,
    RefundPaymentAPIView,
    RefundCompleteAPIView,
    UpdatePaymentAPIView,
    DeletePaymentAPIView,
    FilterPaymentsByStatusAPIView,
    FilterPaymentsByDateAPIView,
)
from .commission import (
    AllCommissionsAPIView,
    CommissionCreateOrderAPIView,
    CommissionSettingsAPIView,
    CommissionVerifyAPIView,
    MarkCommissionAPIView,
    MyCommissionsAPIView,
    UpdateCommissionSettingsAPIView,
)
from .upi_views import PayeeAPIView, ReceivedPaymentsAPIView, SubmitUpiPaymentAPIView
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
    path("refund-complete/", RefundCompleteAPIView.as_view()),
    path("update/", UpdatePaymentAPIView.as_view()),
    path("delete/", DeletePaymentAPIView.as_view()),
    path("filter-status/", FilterPaymentsByStatusAPIView.as_view()),
    path("filter-date/", FilterPaymentsByDateAPIView.as_view()),

    # Razorpay online payment
    path("razorpay/create-order/", RazorpayCreateOrderAPIView.as_view()),
    path("razorpay/verify/", RazorpayVerifyAPIView.as_view()),
    path("razorpay/webhook/", RazorpayWebhookAPIView.as_view()),

    # Customer -> caretaker admin by UPI (no Razorpay)
    path("payee/", PayeeAPIView.as_view()),
    path("upi/submit/", SubmitUpiPaymentAPIView.as_view()),
    path("received/", ReceivedPaymentsAPIView.as_view()),

    # Commission: caretaker admin -> super admin (Razorpay)
    path("commission/settings/", CommissionSettingsAPIView.as_view()),
    path("commission/settings/update/", UpdateCommissionSettingsAPIView.as_view()),
    path("commission/due/", MyCommissionsAPIView.as_view()),
    path("commission/all/", AllCommissionsAPIView.as_view()),
    path("commission/mark/", MarkCommissionAPIView.as_view()),
    path("commission/razorpay/create-order/", CommissionCreateOrderAPIView.as_view()),
    path("commission/razorpay/verify/", CommissionVerifyAPIView.as_view()),
]