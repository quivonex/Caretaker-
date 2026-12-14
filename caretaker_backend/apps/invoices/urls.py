from django.urls import path
from .views import (
    InvoiceDownloadLinkAPIView,
    InvoicePdfAPIView,
    CreateInvoiceAPIView,
    MyInvoicesAPIView,
    AllInvoicesAPIView,
    InvoiceDetailAPIView,
    UpdateInvoiceAPIView,
    CancelInvoiceAPIView,
    FilterInvoicesByStatusAPIView,
    FilterInvoicesByDateAPIView,
    CustomerInvoicesAPIView,
    RegenerateInvoiceAPIView,
)

urlpatterns = [
    path("create/", CreateInvoiceAPIView.as_view()),
    path("my-list/", MyInvoicesAPIView.as_view()),
    path("all-list/", AllInvoicesAPIView.as_view()),
    path("detail/", InvoiceDetailAPIView.as_view()),
    path("update/", UpdateInvoiceAPIView.as_view()),
    path("cancel/", CancelInvoiceAPIView.as_view()),
    path("filter-status/", FilterInvoicesByStatusAPIView.as_view()),
    path("filter-date/", FilterInvoicesByDateAPIView.as_view()),
    path("customer-list/", CustomerInvoicesAPIView.as_view()),
    path("download-link/", InvoiceDownloadLinkAPIView.as_view()),
    path("pdf/", InvoicePdfAPIView.as_view()),
    path("regenerate/", RegenerateInvoiceAPIView.as_view()),
]