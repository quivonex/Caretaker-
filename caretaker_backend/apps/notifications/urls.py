from django.urls import path

from .views import (
    SendNotificationAPIView,
    MyNotificationsAPIView,
    NotificationDetailAPIView,
    MarkNotificationReadAPIView,
    MarkAllNotificationsReadAPIView,
    UnreadNotificationsAPIView,
    DeleteNotificationAPIView,
    DeleteAllNotificationsAPIView,
    FilterNotificationsByTypeAPIView,
    NotificationDashboardAPIView,
)
from .device_views import RegisterDeviceAPIView, UnregisterDeviceAPIView

urlpatterns = [
    path("send/", SendNotificationAPIView.as_view()),
    path("my-list/", MyNotificationsAPIView.as_view()),
    path("detail/", NotificationDetailAPIView.as_view()),
    path("mark-read/", MarkNotificationReadAPIView.as_view()),
    path("mark-all-read/", MarkAllNotificationsReadAPIView.as_view()),
    path("unread/", UnreadNotificationsAPIView.as_view()),
    path("delete/", DeleteNotificationAPIView.as_view()),
    path("delete-all/", DeleteAllNotificationsAPIView.as_view()),
    path("filter-type/", FilterNotificationsByTypeAPIView.as_view()),
    path("dashboard/", NotificationDashboardAPIView.as_view()),

    # Push notifications (Firebase)
    path("device/register/", RegisterDeviceAPIView.as_view()),
    path("device/unregister/", UnregisterDeviceAPIView.as_view()),
]