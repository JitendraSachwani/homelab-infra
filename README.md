# Homelab Infra

Infrastructure-as-Code for bootstrapping and managing my ODROID H4 homelab (Proxmox VE 9.x) with Terraform and Ansible.

---

## Current VMs

### Proxmox

| Name                      | VMID  | IP       | CPU / RAM       | Disk       | Services                                      |
| ------------------------- | ----- | -------- | --------------- | ---------- | --------------------------------------------- |
| `prod-infra-ctrl-01`      | 10101 | 10.0.1.1 | 4c / 4 GB       | —          | IaC controller (`terraform`, `ansible`)       |
| `prod-ci-runner-01`       | 10201 | 10.0.1.2 | 2c / 2 GB       | 20 GB      | GitHub Actions runner                         |
| `prod-core-nas-01`        | 10301 | 10.0.1.3 | 4c / 16 GB      | 20 GB      | NAS                                           |
| `prod-core-networking-01` | 10401 | 10.0.1.4 | 2c / 2 GB       | 20 GB      | [Pi-hole](http://10.0.1.4:8080/admin), Caddy, Newt                                                                                                                               |
| `prod-core-stack-01`      | 10501 | 10.0.1.5 | 2c / 2 GB       | 20 GB      | [Vaultwarden](http://10.0.1.5:8222), [n8n](http://10.0.1.5:5678), [Mealie](http://10.0.1.5:9000)                                                                               |
| `prod-redis-01`           | 20001 | 10.0.2.0 | 1c / 1 GB         | 10 GB      | Redis                                                                                                                                                                            |
| `prod-mysql-01`           | 20101 | 10.0.2.1 | 2c / 2 GB       | 50 GB      | MySQL                                                                                                                                                                            |
| `prod-postgres-01`        | 20201 | 10.0.2.2 | 2c / 2 GB       | 50 GB      | PostgreSQL                                                                                                                                                                       |
| `prod-mongo-01`           | 20301 | 10.0.2.3 | 2c / 2 GB       | 50 GB      | MongoDB                                                                                                                                                                          |
| `prod-observability-01`   | 30001 | 10.0.3.0 | 2c / 2 GB       | 50 GB      | [VictoriaLogs](http://10.0.3.0:9428/select/vmui), [Beszel](http://10.0.3.0:8090)                                                                                                |
| `prod-media-stack-01`     | 50001 | 10.0.5.0 | 4c / 6 GB       | 40 GB      | [Radarr](http://10.0.5.0:7878), [Sonarr](http://10.0.5.0:8989), [Lidarr](http://10.0.5.0:8686), [Prowlarr](http://10.0.5.0:9696), [qBittorrent](http://10.0.5.0:8080)         |
| `prod-proj-mgmt-01`       | 60001 | 10.0.6.0 | 2c / 4 GB       | 20 GB      | [Plane](http://10.0.6.0:8080)                                                                                                                                                    |
| **Total (12 VMs)**        | —     | —        | **29c / 45 GB**   | **350 GB** | —                                                                                                                                                                              |

<sub>All Proxmox VMs use `/16` with gateway `10.0.0.1`; `20 GB` is the `proxmox_vm` module default where not overridden. Disk total excludes `prod-infra-ctrl-01` (size set by template). Service links target LAN IPs.</sub>

### Oracle Cloud (OCI)

| Name                    | Shape                 | IP     | CPU / RAM     | Disk  | Services                                                      |
| ----------------------- | --------------------- | ------ | ------------- | ----- | ------------------------------------------------------------- |
| `prod-cloud-gateway-01` | `VM.Standard.A1.Flex` | Public | 1 OCPU / 6 GB | 50 GB | [Pangolin](https://pangolin.localserver.stream), Gerbil, Traefik |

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

---

## TODO

- [ ] Move Plane (`prod-proj-mgmt-01`, `60001`) from `10.0.6.0/16` to `10.0.4.0/16` (final role/VM name TBD) and migrate VMID to `40001` via Proxmox `vzdump` → `qmrestore` → `terraform state rm` + `import` to avoid data loss.
- [ ] Check Pi-hole blocklist `https://urlhaus.abuse.ch/downloads/hostfile/` (returned HTTP `410` during gravity update; sourced via Firebog's `pihole_updatelists_blocklists_url`).
