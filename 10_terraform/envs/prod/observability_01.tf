module "observability_01" {
  source = "../../modules/proxmox_vm"

  providers = {
    proxmox = proxmox
  }

  name         = "prod-observability-01"
  vm_id        = 30001
  ansible_role = "observability"

  ipv4_address = "10.0.3.0/16"
  ipv4_gateway = "10.0.0.1"

  cores     = 2
  memory_mb = 2048
  disk_gb   = 50

  cloud_init_file_id = proxmox_virtual_environment_file.cloud_init_file.id
  import_disk_id     = proxmox_virtual_environment_download_file.ubuntu_22_jammy_qcow2.id
}
