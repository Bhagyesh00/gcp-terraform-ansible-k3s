output "vm_ip" {
  description = "External IP of the k3s VM"
  value       = google_compute_instance.k3s.network_interface[0].access_config[0].nat_ip
}

output "ssh_user" {
  description = "Linux user for SSH"
  value       = var.ssh_user
}

output "registry_url" {
  description = "Docker registry URL for the Artifact Registry repository"
  value       = "${google_artifact_registry_repository.docker.location}-docker.pkg.dev/${google_artifact_registry_repository.docker.project}/${google_artifact_registry_repository.docker.repository_id}"
}
