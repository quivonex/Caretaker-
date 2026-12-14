from django.apps import AppConfig


class CaretakersConfig(AppConfig):
    default_auto_field = 'django.db.models.BigAutoField'
    name = 'apps.caretakers'

    def ready(self):
        from . import payouts  # noqa: F401  (payout on completed assignment)
