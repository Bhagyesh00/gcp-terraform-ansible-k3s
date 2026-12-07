variable "region" {
  type        = string
  description = "Region of the subnet"
}

variable "my_ip_cidr" {
  type        = string
  description = "Source range allowed to reach SSH (22) and the k3s API (6443)"
}

variable "name_prefix" {
  type        = string
  description = "Prefix for the names of all network resources"
  default     = "demo"
}

variable "subnet_cidr" {
  type        = string
  description = "IP range of the subnet"
  default     = "10.10.0.0/24"
}

variable "vm_tag" {
  type        = string
  description = "Network tag that the admin firewall rule applies to"
  default     = "k3s"
}
