
from django.urls import path

from .views import (
    MyAdminProfileAPIView,
    UpdateMyAdminProfileAPIView,
    CreateCaretakerAdminAPIView,
    ListCaretakerAdminsAPIView,
    CaretakerAdminDetailAPIView,
    UpdateCaretakerAdminAPIView,
    DeleteCaretakerAdminAPIView,
    AssignAdminRegionAPIView,
    UpdateAdminRegionAPIView,
    MyAssignedRegionAPIView,
    FilterAdminsByLocationAPIView,
    ChangeCaretakerAdminStatusAPIView,
)

urlpatterns = [

    # 1. Create Caretaker Admin
    path("create/", CreateCaretakerAdminAPIView.as_view()),

    # 2. List Caretaker Admins
    path("list/", ListCaretakerAdminsAPIView.as_view()),

    # 3. Caretaker Admin Detail
    path("detail/", CaretakerAdminDetailAPIView.as_view()),

    # 4. Update Caretaker Admin
    path("update/", UpdateCaretakerAdminAPIView.as_view()),

    # 5. Delete / Deactivate Admin
    path("delete/", DeleteCaretakerAdminAPIView.as_view()),

    # 6. Assign Region
    path("assign-region/", AssignAdminRegionAPIView.as_view()),

    # 7. Update Assigned Region
    path("update-region/", UpdateAdminRegionAPIView.as_view()),

    # 8. My Assigned Region
    path("my-region/", MyAssignedRegionAPIView.as_view()),
    path("my-profile/", MyAdminProfileAPIView.as_view()),
    path("my-profile/update/", UpdateMyAdminProfileAPIView.as_view()),

    # 9. Filter Admins by Location
    path("filter-location/", FilterAdminsByLocationAPIView.as_view()),

    # 10. Activate / Deactivate Admin
    path("change-status/", ChangeCaretakerAdminStatusAPIView.as_view()),
]
