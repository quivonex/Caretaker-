from datetime import date
from decimal import Decimal
from types import SimpleNamespace

from django.test import SimpleTestCase
from reportlab.pdfbase import pdfmetrics

from .pdf import DEVANAGARI_FONT, render_invoice_pdf


class MarathiPdfTests(SimpleTestCase):
    def test_marathi_invoice_pdf_is_generated(self):
        customer = SimpleNamespace(
            email="customer@example.com",
            phone="9876543210",
            get_full_name=lambda: "रोहित पाटील",
        )
        payment = SimpleNamespace(
            gateway_payment_id=None,
            transaction_id="TXN-1",
            get_payment_method_display=lambda: "UPI",
            get_status_display=lambda: "Success",
        )
        invoice = SimpleNamespace(
            invoice_number="INV-TEST",
            customer=customer,
            payment=payment,
            invoice_date=date(2026, 12, 25),
            description="मराठी सेवा",
            subtotal=Decimal("100.00"),
            tax_amount=Decimal("0"),
            tax_percentage=Decimal("0"),
            discount=Decimal("0"),
            total_amount=Decimal("100.00"),
            status="GENERATED",
            notes="सौजन्यपूर्वक धन्यवाद",
        )
        pdf = render_invoice_pdf(invoice)
        self.assertTrue(pdf.startswith(b"%PDF-"))
        self.assertGreater(len(pdf), 1000)
        self.assertIsNotNone(pdfmetrics.getFont(DEVANAGARI_FONT))
