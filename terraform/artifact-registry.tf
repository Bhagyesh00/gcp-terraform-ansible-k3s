resource "google_artifact_registry_repository" "docker" {
  repository_id = "k3s-demo"
  location      = var.region
  format        = "DOCKER"
  description   = "Docker images for the k3s demo"
  labels        = local.labels
}

# Reader on this one repository only, not on the whole project
resource "google_artifact_registry_repository_iam_member" "vm_reader" {
  project    = google_artifact_registry_repository.docker.project
  location   = google_artifact_registry_repository.docker.location
  repository = google_artifact_registry_repository.docker.name
  role       = "roles/artifactregistry.reader"
  member     = "serviceAccount:${google_service_account.vm.email}"
}
