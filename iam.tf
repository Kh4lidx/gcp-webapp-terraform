resource "google_service_account" "webapp" {
  account_id   = "web-app-sa"
  display_name = "WebApp Service Account"

  depends_on = [google_project_service.apis]
}

resource "google_project_iam_member" "webapp_sa_roles" {
  for_each = toset([
    "roles/logging.logWriter",
    "roles/monitoring.metricWriter",
  ])

  project = var.project_id
  role    = each.value
  member  = "serviceAccount:${google_service_account.webapp.email}"
}

resource "google_artifact_registry_repository_iam_member" "webapp_reader" {
  location   = google_artifact_registry_repository.apps.location
  repository = google_artifact_registry_repository.apps.name
  role       = "roles/artifactregistry.reader"
  member     = "serviceAccount:${google_service_account.webapp.email}"
}
