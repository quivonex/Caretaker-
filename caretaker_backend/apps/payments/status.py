"""Payment status of a care request / instrument request, for every app."""
from decimal import Decimal

PAYMENT_STATUS_LABELS = {
    "UNPAID": "Not paid",
    "PENDING_VERIFICATION": "Paid - waiting for admin to confirm",
    "PARTIALLY_PAID": "Partly paid",
    "PAID": "Paid",
    "NOT_DUE": "No amount set yet",
}


def payment_info(payments, amount_due):
    """[payments]: queryset of Payment for one target."""
    rows = list(payments.filter(is_active=True).values_list("status", "amount"))
    paid = sum((a for s, a in rows if s == "SUCCESS"), Decimal("0"))
    pending = sum((a for s, a in rows if s == "PENDING"), Decimal("0"))
    due = Decimal(amount_due or 0)
    if due <= 0:
        code = "PAID" if paid > 0 else "NOT_DUE"
    elif paid >= due:
        code = "PAID"
    elif pending > 0:
        code = "PENDING_VERIFICATION"
    elif paid > 0:
        code = "PARTIALLY_PAID"
    else:
        code = "UNPAID"
    q = Decimal("0.01")
    return {
        "payment_status": code,
        "payment_status_label": PAYMENT_STATUS_LABELS[code],
        "amount_paid": str(paid.quantize(q)),
        "amount_pending_verification": str(pending.quantize(q)),
        "amount_balance": str(max(due - paid, Decimal("0")).quantize(q)),
    }
