"""Customer -> caretaker admin and admin -> caretaker payments go
straight to the receiver's UPI (QR code / UPI app), not via Razorpay."""
from decimal import Decimal
from urllib.parse import quote


def upi_pay_link(vpa, name, amount, note):
    """upi://pay link; the app shows it as a QR code any UPI app can scan."""
    if not vpa:
        return None
    link = f"upi://pay?pa={quote(vpa)}&pn={quote(name or '')}&cu=INR"
    if amount:
        link += f"&am={Decimal(amount).quantize(Decimal('0.01'))}"
    if note:
        link += f"&tn={quote(note[:60])}"
    return link


def _url(request, field):
    if not field:
        return None
    url = field.url
    return request.build_absolute_uri(url) if request else url


def payee_details(admin_user, request=None):
    """Name, UPI id and QR image of the caretaker admin who receives a
    customer's payment. The care center record wins, then the admin
    profile."""
    if admin_user is None:
        return {"payee_id": None, "payee_name": None, "upi_id": None, "upi_qr": None}
    upi_id, upi_qr, name = "", None, admin_user.get_full_name() or admin_user.email
    center = getattr(admin_user, "care_center", None) if hasattr(admin_user, "care_center") else None
    if center is not None:
        upi_id = center.upi_id
        upi_qr = _url(request, center.upi_qr)
        if center.has_center and center.name:
            name = center.name
    if not upi_id:
        profile = getattr(admin_user, "administrator_profile", None) \
            if hasattr(admin_user, "administrator_profile") else None
        upi_id = getattr(profile, "upi_id", "") or ""
    return {"payee_id": admin_user.id, "payee_name": name,
            "upi_id": upi_id or None, "upi_qr": upi_qr}
