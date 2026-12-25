from decimal import Decimal
from django.shortcuts import get_object_or_404
from django.utils import timezone
from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework import status
from rest_framework.permissions import IsAuthenticated

from apps.accounts.models import User
from apps.payments.models import Payment
from .models import Invoice
from .serializers import InvoiceSerializer


from apps.common.params import read_id
def is_admin(user):
    return user.role in ["SUPER_ADMIN", "CARETAKER_ADMIN"]


def own_invoices(user, queryset):
    """Caretaker admins see invoices only for payments they own."""
    if user.role != "CARETAKER_ADMIN":
        return queryset
    from apps.caretakers.team import own_payments
    return queryset.filter(
        payment__in=own_payments(user, Payment.objects.all())
    )


# 1. Create Invoice - Admin only
class CreateInvoiceAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if not is_admin(request.user):
            return Response(
                {"success": False, "message": "Only Admin can create invoice."},
                status=status.HTTP_403_FORBIDDEN
            )

        payment_id = read_id(request.data, "payment_id")
        if not payment_id:
            return Response(
                {"success": False, "message": "payment_id is required."},
                status=status.HTTP_400_BAD_REQUEST
            )

        payment = get_object_or_404(Payment, id=payment_id)

        if payment.status != "SUCCESS":
            return Response(
                {"success": False, "message": "Invoice can only be created for successful payments."},
                status=status.HTTP_400_BAD_REQUEST
            )

        if Invoice.objects.filter(payment=payment).exists():
            return Response(
                {"success": False, "message": "Invoice already exists for this payment."},
                status=status.HTTP_400_BAD_REQUEST
            )

        tax_percentage = Decimal(str(request.data.get("tax_percentage", 0)))
        discount = Decimal(str(request.data.get("discount", 0)))

        if tax_percentage < 0 or tax_percentage > 100 or discount < 0:
            return Response(
                {"success": False, "message": "Invalid tax or discount value."},
                status=status.HTTP_400_BAD_REQUEST
            )

        subtotal = payment.amount
        tax_amount = (subtotal * tax_percentage / Decimal("100")).quantize(Decimal("0.01"))
        total_amount = subtotal + tax_amount - discount

        if total_amount < 0:
            return Response(
                {"success": False, "message": "Discount cannot exceed subtotal plus tax."},
                status=status.HTTP_400_BAD_REQUEST
            )

        invoice = Invoice.objects.create(
            payment=payment,
            customer=payment.customer,
            subtotal=subtotal,
            tax_percentage=tax_percentage,
            tax_amount=tax_amount,
            discount=discount,
            total_amount=total_amount,
            description=request.data.get("description", ""),
            due_date=request.data.get("due_date") or None,
            status="GENERATED",
            generated_by=request.user,
            notes=request.data.get("notes", "")
        )

        return Response({
            "success": True,
            "message": "Invoice created successfully.",
            "data": InvoiceSerializer(invoice).data
        }, status=status.HTTP_201_CREATED)


# 2. My Invoices - Customer
class MyInvoicesAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        if request.user.role != "CUSTOMER":
            return Response(
                {"success": False, "message": "Only Customer can view own invoices."},
                status=status.HTTP_403_FORBIDDEN
            )

        invoices = Invoice.objects.filter(customer=request.user)
        return Response({
            "success": True,
            "data": InvoiceSerializer(invoices, many=True).data
        })


# 3. All Invoices - Admin
class AllInvoicesAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        if not is_admin(request.user):
            return Response(
                {"success": False, "message": "Only Admin can view all invoices."},
                status=status.HTTP_403_FORBIDDEN
            )

        invoices = own_invoices(request.user, Invoice.objects.all())
        return Response({
            "success": True,
            "count": invoices.count(),
            "data": InvoiceSerializer(invoices, many=True).data
        })


# 4. Invoice Detail
class InvoiceDetailAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        invoice_id = read_id(request.query_params, "invoice_id")
        if not invoice_id:
            return Response(
                {"success": False, "message": "invoice_id is required."},
                status=status.HTTP_400_BAD_REQUEST
            )

        invoice = get_object_or_404(
            own_invoices(request.user, Invoice.objects.all()),
            id=invoice_id
        )

        if not is_admin(request.user) and invoice.customer_id != request.user.id:
            return Response(
                {"success": False, "message": "You do not have permission."},
                status=status.HTTP_403_FORBIDDEN
            )

        return Response({
            "success": True,
            "data": InvoiceSerializer(invoice).data
        })


# 5. Update Invoice - Admin
class UpdateInvoiceAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if not is_admin(request.user):
            return Response(
                {"success": False, "message": "Only Admin can update invoice."},
                status=status.HTTP_403_FORBIDDEN
            )

        invoice_id = read_id(request.data, "invoice_id")
        invoice = get_object_or_404(
            own_invoices(request.user, Invoice.objects.all()),
            id=invoice_id
        )

        if invoice.status == "CANCELLED":
            return Response(
                {"success": False, "message": "Cancelled invoice cannot be updated."},
                status=status.HTTP_400_BAD_REQUEST
            )

        allowed_fields = ["description", "notes", "due_date"]

        for field in allowed_fields:
            if field in request.data:
                setattr(invoice, field, request.data[field])

        invoice.save()

        return Response({
            "success": True,
            "message": "Invoice updated successfully.",
            "data": InvoiceSerializer(invoice).data
        })


# 6. Cancel Invoice - Admin
class CancelInvoiceAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if not is_admin(request.user):
            return Response(
                {"success": False, "message": "Only Admin can cancel invoice."},
                status=status.HTTP_403_FORBIDDEN
            )

        invoice_id = read_id(request.data, "invoice_id")
        invoice = get_object_or_404(
            own_invoices(request.user, Invoice.objects.all()),
            id=invoice_id
        )

        invoice.status = "CANCELLED"
        invoice.save()

        return Response({
            "success": True,
            "message": "Invoice cancelled successfully."
        })


# 7. Filter by Status - Admin
class FilterInvoicesByStatusAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        if not is_admin(request.user):
            return Response(
                {"success": False, "message": "Only Admin can filter invoices."},
                status=status.HTTP_403_FORBIDDEN
            )

        invoice_status = request.query_params.get("status")
        invoices = own_invoices(request.user, Invoice.objects.all())

        if invoice_status:
            invoices = invoices.filter(status=invoice_status.upper())

        return Response({
            "success": True,
            "count": invoices.count(),
            "data": InvoiceSerializer(invoices, many=True).data
        })


# 8. Filter by Date - Admin
class FilterInvoicesByDateAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        if not is_admin(request.user):
            return Response(
                {"success": False, "message": "Only Admin can filter invoices."},
                status=status.HTTP_403_FORBIDDEN
            )

        start_date = request.query_params.get("start_date")
        end_date = request.query_params.get("end_date")

        invoices = own_invoices(request.user, Invoice.objects.all())

        if start_date:
            invoices = invoices.filter(invoice_date__gte=start_date)

        if end_date:
            invoices = invoices.filter(invoice_date__lte=end_date)

        return Response({
            "success": True,
            "count": invoices.count(),
            "data": InvoiceSerializer(invoices, many=True).data
        })


# 9. Customer Invoice Detail List
class CustomerInvoicesAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        if not is_admin(request.user):
            return Response(
                {"success": False, "message": "Only Admin can access customer invoices."},
                status=status.HTTP_403_FORBIDDEN
            )

        customer_id = read_id(request.query_params, "customer_id")
        if not customer_id:
            return Response(
                {"success": False, "message": "customer_id is required."},
                status=status.HTTP_400_BAD_REQUEST
            )

        customer = get_object_or_404(User, id=customer_id, role="CUSTOMER")
        invoices = own_invoices(
            request.user, Invoice.objects.filter(customer=customer))

        return Response({
            "success": True,
            "count": invoices.count(),
            "data": InvoiceSerializer(invoices, many=True).data
        })


# 10. Generate Invoice Again - Admin
class RegenerateInvoiceAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        if not is_admin(request.user):
            return Response(
                {"success": False, "message": "Only Admin can regenerate invoice."},
                status=status.HTTP_403_FORBIDDEN
            )

        invoice_id = read_id(request.data, "invoice_id")
        invoice = get_object_or_404(
            own_invoices(request.user, Invoice.objects.all()),
            id=invoice_id
        )

        if invoice.status == "CANCELLED":
            return Response(
                {"success": False, "message": "Cancelled invoice cannot be regenerated."},
                status=status.HTTP_400_BAD_REQUEST
            )

        invoice.status = "GENERATED"
        invoice.save()

        return Response({
            "success": True,
            "message": "Invoice generated successfully.",
            "data": InvoiceSerializer(invoice).data
        })

# ---------- PDF download ----------
# The app asks for a short-lived signed link (authenticated call), then
# opens that link in the browser / downloads it without a JWT header.
from django.core import signing  # noqa: E402
from django.http import HttpResponse  # noqa: E402
from rest_framework.permissions import AllowAny  # noqa: E402

from .pdf import render_invoice_pdf  # noqa: E402

_LINK_SALT = "invoice-pdf-download"
_LINK_MAX_AGE = 15 * 60  # seconds


def _can_see(user, invoice):
    if user.role == "CARETAKER_ADMIN":
        return own_invoices(user, Invoice.objects.filter(id=invoice.id)).exists()
    return is_admin(user) or invoice.customer_id == user.id


class InvoiceDownloadLinkAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        invoice = get_object_or_404(Invoice, id=read_id(request.data, "invoice_id"))
        if not _can_see(request.user, invoice):
            return Response({"success": False, "message": "Not allowed."},
                            status=status.HTTP_403_FORBIDDEN)
        token = signing.dumps({"i": invoice.id, "u": request.user.id},
                              salt=_LINK_SALT)
        url = request.build_absolute_uri(f"/api/invoices/pdf/?token={token}")
        return Response({
            "success": True,
            "message": "Download link ready.",
            "data": {"url": url, "expires_in": _LINK_MAX_AGE,
                     "file_name": f"{invoice.invoice_number}.pdf"},
        })


class InvoicePdfAPIView(APIView):
    """GET /api/invoices/pdf/?token=... (link from download-link)."""
    permission_classes = [AllowAny]
    authentication_classes = []

    def get(self, request):
        try:
            data = signing.loads(request.query_params.get("token", ""),
                                 salt=_LINK_SALT, max_age=_LINK_MAX_AGE)
        except signing.BadSignature:
            return HttpResponse("This download link is invalid or has expired.",
                                status=403, content_type="text/plain")
        user = get_object_or_404(User, id=data.get("u"))
        invoice = get_object_or_404(Invoice, id=data.get("i"))
        if not _can_see(user, invoice):
            return HttpResponse("This download link is not allowed.",
                                status=403, content_type="text/plain")
        pdf = render_invoice_pdf(invoice)
        response = HttpResponse(pdf, content_type="application/pdf")
        response["Content-Disposition"] = (
            f'attachment; filename="{invoice.invoice_number}.pdf"'
        )
        return response
