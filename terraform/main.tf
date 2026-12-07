module "network" {
  source     = "./modules/network"
  region     = var.region
  my_ip_cidr = var.my_ip_cidr
}
