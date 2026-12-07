terraform {
  required_version = ">= 1.10"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 8.0"
    }
  }

  # Partial configuration: the bucket is not written here, so no project id
  # sits in the code. Pass it at init: make init BUCKET=YOUR-PROJECT-ID-tfstate
  backend "gcs" {
    prefix = "k3s-demo"
  }
}

provider "google" {
  project = var.project_id
  region  = var.region
  zone    = var.zone

  default_labels = local.labels
}

locals {
  labels = {
    project    = "gcp-terraform-ansible-k3s"
    managed-by = "terraform"
  }
}
