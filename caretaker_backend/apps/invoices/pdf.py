"""Builds a simple A4 PDF for an invoice (reportlab)."""
from io import BytesIO

from django.conf import settings
from reportlab.lib import colors
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import getSampleStyleSheet
from reportlab.lib.units import mm
from reportlab.platypus import (
    Paragraph, SimpleDocTemplate, Spacer, Table, TableStyle,
)

INK = colors.HexColor("#1F2933")
MUTED = colors.HexColor("#616E7C")
LINE = colors.HexColor("#D9DEE3")
ACCENT = colors.HexColor("#2F6F6A")


def _money(value):
    return f"Rs. {value:,.2f}"


def render_invoice_pdf(invoice):
    buf = BytesIO()
    doc = SimpleDocTemplate(
        buf, pagesize=A4, leftMargin=18 * mm, rightMargin=18 * mm,
        topMargin=18 * mm, bottomMargin=18 * mm,
        title=invoice.invoice_number,
    )
    styles = getSampleStyleSheet()
    body = styles["BodyText"]
    body.textColor = INK
    body.fontSize = 10
    small = body.clone("small", textColor=MUTED, fontSize=9)
    h1 = styles["Title"].clone("h1", alignment=0, textColor=INK, fontSize=20)

    company = getattr(settings, "RAZORPAY_DISPLAY_NAME", "Caretaker") or "Caretaker"
    customer = invoice.customer
    payment = invoice.payment

    story = [
        Paragraph(company, h1),
        Paragraph("Tax invoice", small),
        Spacer(1, 8 * mm),
    ]

    meta = Table([
        [Paragraph("<b>Invoice number</b>", body), invoice.invoice_number,
         Paragraph("<b>Billed to</b>", body), customer.get_full_name() or customer.email],
        [Paragraph("<b>Invoice date</b>", body), invoice.invoice_date.strftime("%d %b %Y"),
         "", customer.email],
        [Paragraph("<b>Payment</b>", body),
         f"{payment.get_payment_method_display()} - {payment.get_status_display()}",
         "", getattr(customer, "phone", "") or ""],
        [Paragraph("<b>Reference</b>", body),
         payment.gateway_payment_id or payment.transaction_id or "-", "", ""],
    ], colWidths=[32 * mm, 55 * mm, 25 * mm, 62 * mm])
    meta.setStyle(TableStyle([
        ("FONTSIZE", (0, 0), (-1, -1), 10),
        ("TEXTCOLOR", (0, 0), (-1, -1), INK),
        ("VALIGN", (0, 0), (-1, -1), "TOP"),
        ("BOTTOMPADDING", (0, 0), (-1, -1), 4),
    ]))
    story += [meta, Spacer(1, 10 * mm)]

    rows = [["Description", "Amount"],
            [Paragraph(invoice.description or "Service", body), _money(invoice.subtotal)]]
    if invoice.tax_amount:
        rows.append([f"Tax ({invoice.tax_percentage}%)", _money(invoice.tax_amount)])
    if invoice.discount:
        rows.append(["Discount", f"- {_money(invoice.discount)}"])
    rows.append(["Total", _money(invoice.total_amount)])

    items = Table(rows, colWidths=[134 * mm, 40 * mm])
    items.setStyle(TableStyle([
        ("FONTSIZE", (0, 0), (-1, -1), 10),
        ("TEXTCOLOR", (0, 0), (-1, -1), INK),
        ("FONTNAME", (0, 0), (-1, 0), "Helvetica-Bold"),
        ("BACKGROUND", (0, 0), (-1, 0), colors.HexColor("#F3F5F7")),
        ("LINEBELOW", (0, 0), (-1, -1), 0.5, LINE),
        ("ALIGN", (1, 0), (1, -1), "RIGHT"),
        ("FONTNAME", (0, -1), (-1, -1), "Helvetica-Bold"),
        ("TEXTCOLOR", (0, -1), (-1, -1), ACCENT),
        ("TOPPADDING", (0, 0), (-1, -1), 7),
        ("BOTTOMPADDING", (0, 0), (-1, -1), 7),
    ]))
    story += [items, Spacer(1, 12 * mm)]

    if invoice.status == "CANCELLED":
        story.append(Paragraph("<b>This invoice has been cancelled.</b>", body))
    if invoice.notes:
        story.append(Paragraph(invoice.notes, small))
    story.append(Spacer(1, 6 * mm))
    story.append(Paragraph("Thank you for choosing us. This is a computer-generated invoice.", small))

    doc.build(story)
    return buf.getvalue()
