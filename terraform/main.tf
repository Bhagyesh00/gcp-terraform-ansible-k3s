module "network" {
  source     = "./modules/network"
  region     = var.region
  my_ip_cidr = var.my_ip_cidr
}

# Own service account, not the default compute one (which often has the broad Editor role)
resource "google_service_account" "vm" {
  account_id   = "k3s-vm"
  display_name = "k3s demo VM"
}

# Least privilege: the VM may write logs and metrics, and read one
# Artifact Registry repository (artifact-registry.tf)
resource "google_project_iam_member" "vm_logs" {
  project = var.project_id
  role    = "roles/logging.logWriter"
  member  = "serviceAccount:${google_service_account.vm.email}"
}

resource "google_project_iam_member" "vm_metrics" {
  project = var.project_id
  role    = "roles/monitoring.metricWriter"
  member  = "serviceAccount:${google_service_account.vm.email}"
}

resource "google_compute_instance" "k3s" {
  name         = "k3s-1"
  machine_type = var.machine_type
  zone         = var.zone
  tags         = [module.network.vm_tag]
  labels       = local.labels

  boot_disk {
    initialize_params {
      image  = "ubuntu-os-cloud/ubuntu-2404-lts-amd64"
      size   = 30
      type   = "pd-balanced"
      labels = local.labels
    }
  }

  network_interface {
    subnetwork = module.network.subnet_id
    access_config {} # ephemeral public IP
  }

  metadata = {
    # Only the key below may log in, not keys set on the whole project
    block-project-ssh-keys = "TRUE"
    ssh-keys               = "${var.ssh_user}:${trimspace(file(pathexpand(var.ssh_public_key_path)))}"
  }

  service_account {
    email  = google_service_account.vm.email
    scopes = ["cloud-platform"] # real limits come from the IAM roles
  }

  shielded_instance_config {
    enable_secure_boot          = true
    enable_vtpm                 = true
    enable_integrity_monitoring = true
  }

  depends_on = [
    google_project_iam_member.vm_logs,
    google_project_iam_member.vm_metrics,
  ]
}
