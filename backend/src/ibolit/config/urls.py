from django.contrib import admin
from django.urls import include, path
from django.views.generic import TemplateView
from drf_spectacular.views import SpectacularAPIView, SpectacularSwaggerSplitView

from ibolit.core import views as core_views

admin.site.site_header = "iBolit admin"

urlpatterns = [
    path("health", core_views.health, name="health"),
    path("api/v1/", include("ibolit.config.api_urls")),
    path("api/schema", SpectacularAPIView.as_view(), name="schema"),
    path("api/docs", SpectacularSwaggerSplitView.as_view(url_name="schema"), name="swagger-ui"),
    path("admin/", admin.site.urls),
    path("doctor/", TemplateView.as_view(template_name="staff/calls.html", extra_context={"role": "doctor", "heading": "Кабинет врача"}), name="doctor-page"),
    path("patient/", TemplateView.as_view(template_name="staff/calls.html", extra_context={"role": "patient", "heading": "Звонок пациента"}), name="patient-page"),
    path("clinic/", TemplateView.as_view(template_name="staff/clinic.html"), name="clinic-page"),
]

handler404 = "ibolit.core.problems.handler404"
handler500 = "ibolit.core.problems.handler500"

