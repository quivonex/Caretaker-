from django.urls import path

from .admin_views import AdminCustomerDetailAPIView, AdminCustomerListAPIView
from .views import (
    AddCustomerAddressAPIView,
    CustomerAddressListAPIView,
    CustomerAddressDetailAPIView,
    UpdateCustomerAddressAPIView,
    DeleteCustomerAddressAPIView,
    SetDefaultCustomerAddressAPIView,
)


urlpatterns = [

    # API 01: Add Address - Customer Mobile App
    path(
        "address/add/",
        AddCustomerAddressAPIView.as_view(),
        name="customer-address-add"
    ),

    # API 02: List Addresses - Customer Mobile App
    path(
        "address/list/",
        CustomerAddressListAPIView.as_view(),
        name="customer-address-list"
    ),

    # API 03: Address Detail - Customer Mobile App
    path(
        "address/detail/",
        CustomerAddressDetailAPIView.as_view(),
        name="customer-address-detail"
    ),

    # API 04: Update Address - Customer Mobile App
    path(
        "address/update/",
        UpdateCustomerAddressAPIView.as_view(),
        name="customer-address-update"
    ),

    # API 05: Delete Address - Customer Mobile App
    path(
        "address/delete/",
        DeleteCustomerAddressAPIView.as_view(),
        name="customer-address-delete"
    ),

    # API 06: Set Default Address - Customer Mobile App
    path(
        "address/set-default/",
        SetDefaultCustomerAddressAPIView.as_view(),
        name="customer-address-set-default"
    ),

    # Admin panel: customer list and full customer details
    path("admin/list/", AdminCustomerListAPIView.as_view(), name="admin-customer-list"),
    path("admin/detail/", AdminCustomerDetailAPIView.as_view(), name="admin-customer-detail"),
]
