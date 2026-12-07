resource "google_compute_network" "vpc" {
  name                    = "${var.name_prefix}-vpc"
  auto_create_subnetworks = false
}

resource "google_compute_subnetwork" "subnet" {
  name                     = "${var.name_prefix}-subnet"
  region                   = var.region
  network                  = google_compute_network.vpc.id
  ip_cidr_range            = var.subnet_cidr
  private_ip_google_access = true
}

# SSH and the Kubernetes API: only from your own public IP
resource "google_compute_firewall" "admin" {
  name          = "${var.name_prefix}-allow-admin"
  network       = google_compute_network.vpc.name
  direction     = "INGRESS"
  source_ranges = [var.my_ip_cidr]
  target_tags   = [var.vm_tag]

  allow {
    protocol = "tcp"
    ports    = ["22", "6443"]
  }
}

# Traffic between machines inside the subnet
resource "google_compute_firewall" "internal" {
  name          = "${var.name_prefix}-allow-internal"
  network       = google_compute_network.vpc.name
  direction     = "INGRESS"
  source_ranges = [var.subnet_cidr]

  allow {
    protocol = "tcp"
  }

  allow {
    protocol = "udp"
  }

  allow {
    protocol = "icmp"
  }
}
