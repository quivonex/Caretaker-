from django.core.management.base import BaseCommand
from django.utils import timezone

from apps.subscriptions.models import CustomerSubscription


class Command(BaseCommand):
    help = "Expire active subscriptions whose end date has passed."

    def handle(self, *args, **options):
        count = CustomerSubscription.objects.filter(
            status="ACTIVE",
            end_date__lt=timezone.localdate(),
        ).update(status="EXPIRED", updated_at=timezone.now())
        self.stdout.write(self.style.SUCCESS(
            f"Expired {count} subscription(s)."))
