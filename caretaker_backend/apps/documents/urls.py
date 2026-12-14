from django.urls import path
from .views import (
    UploadDocumentAPIView,
    MyDocumentsAPIView,
    AllDocumentsAPIView,
    DocumentDetailAPIView,
    UpdateDocumentAPIView,
    DeleteDocumentAPIView,
    ApproveDocumentAPIView,
    RejectDocumentAPIView,
    FilterDocumentsByTypeAPIView,
    FilterDocumentsByStatusAPIView,
)

urlpatterns = [
    path("upload/", UploadDocumentAPIView.as_view()),
    path("my-list/", MyDocumentsAPIView.as_view()),
    path("all-list/", AllDocumentsAPIView.as_view()),
    path("detail/", DocumentDetailAPIView.as_view()),
    path("update/", UpdateDocumentAPIView.as_view()),
    path("delete/", DeleteDocumentAPIView.as_view()),
    path("approve/", ApproveDocumentAPIView.as_view()),
    path("reject/", RejectDocumentAPIView.as_view()),
    path("filter-type/", FilterDocumentsByTypeAPIView.as_view()),
    path("filter-status/", FilterDocumentsByStatusAPIView.as_view()),
]