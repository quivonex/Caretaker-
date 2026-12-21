"""
URL configuration for config project.

The `urlpatterns` list routes URLs to views. For more information please see:
    https://docs.djangoproject.com/en/5.2/topics/http/urls/
Examples:
Function views
    1. Add an import:  from my_app import views
    2. Add a URL to urlpatterns:  path('', views.home, name='home')
Class-based views
    1. Add an import:  from other_app.views import Home
    2. Add a URL to urlpatterns:  path('', Home.as_view(), name='home')
Including another URLconf
    1. Import the include() function: from django.urls import include, path
    2. Add a URL to urlpatterns:  path('blog/', include('blog.urls'))
"""
from django.contrib import admin
from django.urls import path, include
from django.conf import settings
from django.conf.urls.static import static

urlpatterns = [
    path("admin/", admin.site.urls),

    # Accounts APIs
    path("api/accounts/", include("apps.accounts.urls")),

    # Customer APIs
    path("api/customers/", include("apps.customers.urls")),
    
    path(
    "api/patients/",
    include("apps.patients.urls")
),
    
    # Services APIs
path("api/services/", include("apps.services.urls")),

path("api/locations/", include("apps.locations.urls")),

path("api/caretakers/", include("apps.caretakers.urls")),

path("api/care-requests/", include("apps.care_requests.urls")),

# Administrators APIs
path("api/administrators/", include("apps.administrators.urls")),

path("api/availability/", include("apps.availability.urls")),

path("api/assignments/", include("apps.assignments.urls")),

path("api/attendance/", include("apps.attendance.urls")),

path("api/service-tracking/", include("apps.service_tracking.urls")),

path("api/subscriptions/", include("apps.subscriptions.urls")),

path("api/payments/", include("apps.payments.urls")),

path("api/invoices/", include("apps.invoices.urls")),

path("api/ratings/", include("apps.ratings.urls")),

path("api/performance/", include("apps.performance.urls")),

path("api/complaints/", include("apps.complaints.urls")),
path("api/equipment/", include("apps.equipment.urls")),
path("api/centers/", include("apps.centers.urls")),

path("api/notifications/", include("apps.notifications.urls")),

path("api/documents/", include("apps.documents.urls")),

path("api/reports/", include("apps.reports.urls")),

path("api/audit-logs/", include("apps.audit_logs.urls")),

path("api/ai-assistant/", include("apps.ai_assistant.urls")),

]

if settings.DEBUG:
    urlpatterns += static(
        settings.MEDIA_URL,
        document_root=settings.MEDIA_ROOT
    )

