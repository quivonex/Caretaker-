from django.urls import path

from .views import (
    CreateServiceCategoryAPIView,
    ServiceCategoryListAPIView,
    CreateCareServiceAPIView,
    CareServiceListAPIView,
    CareServiceDetailAPIView,
    UpdateCareServiceAPIView,
    DeleteCareServiceAPIView,
    ServicesByCategoryAPIView,
)


urlpatterns = [

    # API 01: Create Category - Super Admin Panel
    path(
        "category/create/",
        CreateServiceCategoryAPIView.as_view(),
        name="service-category-create"
    ),

    # API 02: List Categories - Customer & Caretaker Mobile App
    path(
        "category/list/",
        ServiceCategoryListAPIView.as_view(),
        name="service-category-list"
    ),

    # API 03: Create Service - Super Admin Panel
    path(
        "create/",
        CreateCareServiceAPIView.as_view(),
        name="care-service-create"
    ),

    # API 04: List Services - Customer & Caretaker Mobile App
    path(
        "list/",
        CareServiceListAPIView.as_view(),
        name="care-service-list"
    ),

    # API 05: Service Detail - Customer & Caretaker Mobile App
    path(
        "detail/",
        CareServiceDetailAPIView.as_view(),
        name="care-service-detail"
    ),

    # API 06: Update Service - Super Admin Panel
    path(
        "update/",
        UpdateCareServiceAPIView.as_view(),
        name="care-service-update"
    ),

    # API 07: Deactivate Service - Super Admin Panel
    path(
        "delete/",
        DeleteCareServiceAPIView.as_view(),
        name="care-service-delete"
    ),

    # API 08: Services By Category - Customer & Caretaker Mobile App
    path(
        "by-category/",
        ServicesByCategoryAPIView.as_view(),
        name="services-by-category"
    ),
]