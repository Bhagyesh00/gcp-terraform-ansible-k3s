# Required: no default, so Terraform stops if they are missing
variable "project_id" {
  type        = string
  description = "Google Cloud project id"
}

variable "my_ip_cidr" {
  type        = string
  description = "Your public IP as a /32 CIDR, for SSH and the k3s API. Example: 203.0.113.10/32"

  validation {
    condition     = can(cidrhost(var.my_ip_cidr, 0)) && endswith(var.my_ip_cidr, "/32") && !can(regex(":", var.my_ip_cidr))
    error_message = "my_ip_cidr must be one IPv4 address as /32, such as 203.0.113.10/32."
  }
}

# Defaults
variable "region" {
  type    = string
  default = "asia-south1"
}

variable "zone" {
  type    = string
  default = "asia-south1-a"
}

variable "ssh_user" {
  type        = string
  description = "Linux user that gets the SSH key. Also used by the inventory script."
  default     = "ubuntu"
}

variable "ssh_public_key_path" {
  type        = string
  description = "Path to the SSH public key file (never the private key)"
  default     = "~/.ssh/id_ed25519.pub"
}

variable "machine_type" {
  type        = string
  description = "Compute Engine machine type"
  # e2-medium: 2 vCPU and 4 GB RAM. k3s needs at least 2 GB; the rest is room for a few pods.
  default = "e2-medium"
}
