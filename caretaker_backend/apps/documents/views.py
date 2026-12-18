from django.utils import timezone
from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework import status
from rest_framework.permissions import IsAuthenticated

from apps.accounts.models import User
from .models import Document
from .serializers import DocumentSerializer


def is_admin(user):
    return user.role in ["SUPER_ADMIN", "CARETAKER_ADMIN"]


# 1. Upload Document
class UploadDocumentAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        data = request.data.copy()

        if is_admin(request.user) and data.get("user_id"):
            try:
                target_user = User.objects.get(
                    id=data.get("user_id"),
                    is_active=True
                )
            except User.DoesNotExist:
                return Response({
                    "success": False,
                    "message": "User not found."
                }, status=status.HTTP_404_NOT_FOUND)
        else:
            target_user = request.user

        serializer = DocumentSerializer(data=data)

        if serializer.is_valid():
            document = serializer.save(
                user=target_user,
                uploaded_by=request.user
            )

            return Response({
                "success": True,
                "message": "Document uploaded successfully.",
                "data": DocumentSerializer(document).data
            }, status=status.HTTP_201_CREATED)

        return Response({
            "success": False,
            "errors": serializer.errors
        }, status=status.HTTP_400_BAD_REQUEST)


# 2. My Documents
class MyDocumentsAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):

        documents = Document.objects.filter(
            user=request.user,
            is_active=True
        )

        return Response({
            "success": True,
            "count": documents.count(),
            "data": DocumentSerializer(
                documents, many=True
            ).data
        })


# 3. All Documents - Admin
class AllDocumentsAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can view all documents."
            }, status=status.HTTP_403_FORBIDDEN)

        documents = Document.objects.filter(is_active=True)
        # A caretaker admin sees only the documents of their own caretakers.
        if request.user.role == "CARETAKER_ADMIN":
            from apps.caretakers.team import team_user_ids
            documents = documents.filter(user_id__in=team_user_ids(request.user))
        user_id = request.query_params.get("user_id")
        if user_id:
            documents = documents.filter(user_id=user_id)

        return Response({
            "success": True,
            "count": documents.count(),
            "data": DocumentSerializer(
                documents, many=True
            ).data
        })


# 4. Document Detail
class DocumentDetailAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):

        document_id = request.query_params.get("document_id")

        if not document_id:
            return Response({
                "success": False,
                "message": "document_id is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        try:
            document = Document.objects.get(
                id=document_id,
                is_active=True
            )
        except Document.DoesNotExist:
            return Response({
                "success": False,
                "message": "Document not found."
            }, status=status.HTTP_404_NOT_FOUND)

        if document.user_id != request.user.id and not is_admin(request.user):
            return Response({
                "success": False,
                "message": "You do not have permission."
            }, status=status.HTTP_403_FORBIDDEN)

        return Response({
            "success": True,
            "data": DocumentSerializer(document).data
        })


# 5. Update Document
class UpdateDocumentAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def patch(self, request):

        document_id = request.data.get("document_id")

        try:
            document = Document.objects.get(
                id=document_id,
                is_active=True
            )
        except Document.DoesNotExist:
            return Response({
                "success": False,
                "message": "Document not found."
            }, status=status.HTTP_404_NOT_FOUND)

        if document.user_id != request.user.id and not is_admin(request.user):
            return Response({
                "success": False,
                "message": "You do not have permission."
            }, status=status.HTTP_403_FORBIDDEN)

        if not is_admin(request.user) and document.status == "APPROVED":
            return Response({
                "success": False,
                "message": "Approved documents cannot be updated."
            }, status=status.HTTP_400_BAD_REQUEST)

        serializer = DocumentSerializer(
            document,
            data=request.data,
            partial=True
        )

        if serializer.is_valid():
            updated_document = serializer.save()

            if not is_admin(request.user):
                updated_document.status = "PENDING"
                updated_document.verified_by = None
                updated_document.verified_at = None
                updated_document.save()

            return Response({
                "success": True,
                "message": "Document updated successfully.",
                "data": DocumentSerializer(updated_document).data
            })

        return Response({
            "success": False,
            "errors": serializer.errors
        }, status=status.HTTP_400_BAD_REQUEST)


# 6. Delete Document - Soft Delete
class DeleteDocumentAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def delete(self, request):

        document_id = request.data.get("document_id")

        try:
            document = Document.objects.get(
                id=document_id,
                is_active=True
            )
        except Document.DoesNotExist:
            return Response({
                "success": False,
                "message": "Document not found."
            }, status=status.HTTP_404_NOT_FOUND)

        if document.user_id != request.user.id and not is_admin(request.user):
            return Response({
                "success": False,
                "message": "You do not have permission."
            }, status=status.HTTP_403_FORBIDDEN)

        document.is_active = False
        document.save()

        return Response({
            "success": True,
            "message": "Document deleted successfully."
        })


# 7. Approve Document - Admin
class ApproveDocumentAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can approve documents."
            }, status=status.HTTP_403_FORBIDDEN)

        document_id = request.data.get("document_id")

        try:
            document = Document.objects.get(
                id=document_id,
                is_active=True
            )
        except Document.DoesNotExist:
            return Response({
                "success": False,
                "message": "Document not found."
            }, status=status.HTTP_404_NOT_FOUND)

        document.status = "APPROVED"
        document.admin_remarks = request.data.get(
            "admin_remarks", ""
        )
        document.verified_by = request.user
        document.verified_at = timezone.now()
        document.save()

        return Response({
            "success": True,
            "message": "Document approved successfully.",
            "data": DocumentSerializer(document).data
        })


# 8. Reject Document - Admin
class RejectDocumentAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can reject documents."
            }, status=status.HTTP_403_FORBIDDEN)

        document_id = request.data.get("document_id")
        remarks = request.data.get("admin_remarks")

        if not remarks:
            return Response({
                "success": False,
                "message": "admin_remarks is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        try:
            document = Document.objects.get(
                id=document_id,
                is_active=True
            )
        except Document.DoesNotExist:
            return Response({
                "success": False,
                "message": "Document not found."
            }, status=status.HTTP_404_NOT_FOUND)

        document.status = "REJECTED"
        document.admin_remarks = remarks
        document.verified_by = request.user
        document.verified_at = timezone.now()
        document.save()

        return Response({
            "success": True,
            "message": "Document rejected successfully.",
            "data": DocumentSerializer(document).data
        })


# 9. Filter Documents By Type
class FilterDocumentsByTypeAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):

        document_type = request.query_params.get("document_type")

        if not document_type:
            return Response({
                "success": False,
                "message": "document_type is required."
            }, status=status.HTTP_400_BAD_REQUEST)

        documents = Document.objects.filter(
            document_type=document_type,
            is_active=True
        )

        if not is_admin(request.user):
            documents = documents.filter(user=request.user)

        return Response({
            "success": True,
            "count": documents.count(),
            "data": DocumentSerializer(
                documents, many=True
            ).data
        })


# 10. Filter Documents By Status - Admin
class FilterDocumentsByStatusAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):

        if not is_admin(request.user):
            return Response({
                "success": False,
                "message": "Only Admin can filter all documents."
            }, status=status.HTTP_403_FORBIDDEN)

        document_status = request.query_params.get("status")

        if document_status not in ["PENDING", "APPROVED", "REJECTED"]:
            return Response({
                "success": False,
                "message": "Valid status: PENDING, APPROVED, REJECTED."
            }, status=status.HTTP_400_BAD_REQUEST)

        documents = Document.objects.filter(
            status=document_status,
            is_active=True
        )

        return Response({
            "success": True,
            "count": documents.count(),
            "data": DocumentSerializer(
                documents, many=True
            ).data
        })