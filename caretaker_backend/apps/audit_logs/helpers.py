from django.db import DatabaseError


SENSITIVE_NAMES = (
    "password", "code", "otp", "token", "aadhaar", "bank_account",
    "account_number", "ifsc", "upi",
)


def _clean(value, key=""):
    if any(word in key.lower() for word in SENSITIVE_NAMES):
        return "[REDACTED]"
    if isinstance(value, dict):
        return {k: _clean(v, str(k)) for k, v in value.items()}
    if isinstance(value, (list, tuple)):
        return [_clean(v, key) for v in value]
    return value


def log_action(request, action, module, obj, description,
               old_data=None, new_data=None):
    """Best-effort audit logging. Logging failures never stop the action."""
    try:
        from .models import AuditLog

        user = getattr(request, "user", None)
        if not getattr(user, "is_authenticated", False):
            user = None
        if user is None and obj is not None and getattr(obj, "role", None):
            user = obj
        meta = getattr(request, "META", {})
        if obj is not None and not isinstance(obj, (dict, str, int)):
            try:
                object_id = str(obj.pk)
            except AttributeError:
                object_id = str(obj)
        else:
            object_id = str(obj) if obj is not None else None

        AuditLog.objects.create(
            user=user,
            action=action,
            module=module,
            object_id=object_id,
            description=description,
            old_data=_clean(old_data or {}),
            new_data=_clean(new_data or {}),
            ip_address=meta.get("REMOTE_ADDR"),
            request_method=getattr(request, "method", ""),
            endpoint=getattr(request, "path", ""),
            user_agent=meta.get("HTTP_USER_AGENT", ""),
        )
    except DatabaseError:
        # Audit storage is deliberately best-effort.
        return None
