# ==========================================================
# Firebase Cloud Messaging (push notifications)
#
# Every Notification row that is saved is also pushed to the
# recipient's phones / browsers (see signals.py).
#
# .env, either:
#   FIREBASE_CREDENTIALS_FILE=firebase-service-account.json
#   (path relative to the backend folder, or an absolute path)
# or, when the organization blocks service account keys:
#   FIREBASE_PROJECT_ID=caretaker-465cb
#   and log in once with:
#   gcloud auth application-default login
# ==========================================================
import logging
import threading
from pathlib import Path

from django.conf import settings

logger = logging.getLogger(__name__)

_app = None
_lock = threading.Lock()
_warned = False

# Must match PushService.channelId in the mobile app.
ANDROID_CHANNEL_ID = "caretaker_alerts"


def _firebase_app():
    """Starts the Firebase Admin SDK once. Returns None if not set up."""
    global _app
    if _app is not None:
        return _app

    path = settings.FIREBASE_CREDENTIALS_FILE
    if not path:
        return _firebase_app_from_gcloud()
    path = Path(path)
    if not path.is_absolute():
        path = Path(settings.BASE_DIR) / path
    if not path.exists():
        logger.warning("Firebase credentials file not found: %s", path)
        return None

    with _lock:
        if _app is None:
            import firebase_admin
            from firebase_admin import credentials
            _app = firebase_admin.initialize_app(
                credentials.Certificate(str(path))
            )
    return _app


def _firebase_app_from_gcloud():
    """Uses Google Application Default Credentials (no key file)."""
    global _app
    project_id = settings.FIREBASE_PROJECT_ID
    if not project_id:
        return None
    with _lock:
        if _app is None:
            import firebase_admin
            from firebase_admin import credentials
            try:
                _app = firebase_admin.initialize_app(
                    credentials.ApplicationDefault(),
                    {"projectId": project_id},
                )
            except Exception:
                logger.warning(
                    "Firebase: no Google credentials found. Run "
                    "'gcloud auth application-default login'."
                )
                return None
    return _app


def is_configured():
    return _firebase_app() is not None


def send_to_user(user_id, title, body, data=None):
    """Sends one push to every registered device of a user."""
    from firebase_admin import messaging
    from .models import DeviceToken

    global _warned
    app = _firebase_app()
    if app is None:
        if not _warned:
            _warned = True
            logger.warning(
                "Push notifications are OFF: put the Firebase service account "
                "JSON at FIREBASE_CREDENTIALS_FILE (or set FIREBASE_PROJECT_ID). "
                "The app still shows new notifications while it is open."
            )
        return 0

    tokens = list(
        DeviceToken.objects.filter(user_id=user_id)
        .values_list("token", flat=True)
    )
    if not tokens:
        return 0

    data = {k: str(v) for k, v in (data or {}).items() if v is not None}

    message = messaging.MulticastMessage(
        tokens=tokens,
        notification=messaging.Notification(title=title, body=body),
        data=data,
        # Shown in the phone's notification bar (heads-up) on the
        # high-importance channel the app creates (PushService).
        android=messaging.AndroidConfig(
            priority="high",
            notification=messaging.AndroidNotification(
                channel_id=ANDROID_CHANNEL_ID,
                sound="default",
                default_vibrate_timings=True,
                click_action="FLUTTER_NOTIFICATION_CLICK",
            ),
        ),
        apns=messaging.APNSConfig(
            payload=messaging.APNSPayload(aps=messaging.Aps(sound="default")),
        ),
        webpush=messaging.WebpushConfig(
            notification=messaging.WebpushNotification(
                title=title, body=body, icon="/icons/Icon-192.png",
            ),
        ),
    )

    response = messaging.send_each_for_multicast(message, app=app)

    # Remove tokens of uninstalled apps / logged out browsers.
    dead = []
    for token, result in zip(tokens, response.responses):
        if not result.success and isinstance(
            result.exception,
            (messaging.UnregisteredError, messaging.SenderIdMismatchError),
        ):
            dead.append(token)
    if dead:
        DeviceToken.objects.filter(token__in=dead).delete()

    return response.success_count


def send_in_background(user_id, title, body, data=None):
    """Push without slowing down the API response."""
    def run():
        try:
            send_to_user(user_id, title, body, data)
        except Exception:
            logger.exception("Push notification failed")

    threading.Thread(target=run, daemon=True).start()
