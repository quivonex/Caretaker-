from django.urls import path

from .views import CenterDetailAPIView, CenterListAPIView, MyCenterAPIView, SaveCenterAPIView

urlpatterns = [
    path("my/", MyCenterAPIView.as_view()),
    path("save/", SaveCenterAPIView.as_view()),
    path("list/", CenterListAPIView.as_view()),
    path("detail/", CenterDetailAPIView.as_view()),
]
