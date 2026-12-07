output "network_id" {
  description = "Id of the VPC"
  value       = google_compute_network.vpc.id
}

output "subnet_id" {
  description = "Id of the subnet"
  value       = google_compute_subnetwork.subnet.id
}

output "subnet_cidr" {
  description = "IP range of the subnet"
  value       = google_compute_subnetwork.subnet.ip_cidr_range
}

output "vm_tag" {
  description = "Network tag for VMs that should accept SSH and the k3s API"
  value       = var.vm_tag
}
