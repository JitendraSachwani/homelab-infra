# Homelab Infra

Infrastructure-as-Code for bootstrapping and managing my ODROID H4 homelab (Proxmox VE 9.x) with Terraform and Ansible.

---

## High Level Architecture

- Host OS: Proxmox VE 9.x
- Storage: BTRFS with subvolumes for VMs, LXCs, and ISOs
- Dedicated disks: SSD for SLOG and scratch
- IaC controller: Ubuntu VM running Terraform and Ansible
- VMs, LXCs, and cloud gateway: Defined and managed under `10_terraform/`
  - Proxmox VM definitions: `10_terraform/modules/proxmox_vm`
  - Proxmox LXC definitions: `10_terraform/modules/proxmox_lxc`
  - Oracle Cloud gateway: `10_terraform/modules/oracle_cloud`
  - Environment-specific resources: `10_terraform/envs/prod`

---

## Repository Structure

- [`00_bootstrap/`](./00_bootstrap/README.md) — One-time Proxmox auto-install ISO and first-boot setup
- [`10_terraform/`](./10_terraform/README.md) — Infrastructure lifecycle, sizing, placement, and conventions
- [`20_ansible/`](./20_ansible/README.md) — OS configuration, services, and validation
- [`90_scripts/`](./90_scripts/README.md) — Helper wrapper scripts for Terraform and Ansible workflows
- `99_docs/` — Architecture notes, decisions, and [deployment guide](./99_docs/deployment.md)
- [`CONTEXT.md`](./CONTEXT.md) — Working rules and repository conventions

---

## Workflow

1. **Bootstrap** — One-time Proxmox VE 9 auto-install ISO that sets up storage, templates, and the IaC controller VM. See [`00_bootstrap/README.md`](./00_bootstrap/README.md).
2. **Deploy** — Pushes to `master` run [`.github/workflows/ci_deploy.yml`](./.github/workflows/ci_deploy.yml) on a self-hosted runner, which triggers [`90_scripts/deploy_prod.sh`](./90_scripts/deploy_prod.sh) on the IaC controller (`10.0.1.1`) via SSH forced command. See [`99_docs/deployment.md`](./99_docs/deployment.md) for the full CI/CD flow and manual deploy guide.
   - **Terraform** creates/updates infrastructure lifecycle (VMs, LXCs, networking, cloud gateway).
   - **Ansible** generates inventory from Terraform outputs, then configures and validates services.
3. **Environments** — Isolated by directory (`10_terraform/envs/<env>`), not branches; separate state, variables, and inventory per environment (currently `prod` only).
