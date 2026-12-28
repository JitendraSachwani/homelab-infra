# Bootstrap

This directory contains one-time Proxmox VE 9 installation and first-boot logic to generate a **fully automated Proxmox VE 9 installer ISO** with:

- BTRFS RAID1 root
- Deterministic networking
- Post-install first-boot provisioning
- IaC controller cloud-init template creation

Scripts in this directory:

- Are intended to run once
- Should NOT be rerun on an existing system
- Handle disk layout, storage, and initial VM creation

If you need to re-run anything here, something upstream is wrong.

---

## Files

- `auto-install-answer.toml` — Proxmox automated install answer file
- `first-boot.sh` — One-time post-install bootstrap script (storage, repos, IaC template)
- `manage-iac-controller.sh` — Helper to `create`, `remove`, or `recreate` the IaC controller VM (`prod-infra-ctrl-01`)

---

## Requirements

- Linux host
- `proxmox-auto-install-assistant` available in `$PATH`
- Proxmox VE 9.1+ installer ISO

---

## Pre-install Requirements

Before generating the ISO and installing Proxmox, replace any environment- or hardware-specific variables in:

- `auto-install-answer.toml`
- `first-boot.sh`
- `manage-iac-controller.sh`

This includes (but is not limited to):

- Disk IDs (`/dev/disk/by-id/...`)
- Storage names
- Network bridges
- VM / LXC resource defaults

**Note:** Always use the correct disk IDs obtained from the installer shell to avoid accidental data loss.

---

## Build Auto-Install ISO

1. Download the official Proxmox VE 9.1+ ISO.
2. Run the following command **from this directory**:

```bash
proxmox-auto-install-assistant prepare-iso \
  </path/to/proxmox-ve-9.iso> \
  --answer-file auto-install-answer.toml \
  --first-boot first-boot.sh \
  --output pve_auto.iso
```

This produces:

```bash
pve_auto.iso
```

3. Boot the target machine (ODROID H4) using `pve_auto.iso` to perform a fully unattended install and execute the first-boot logic.

---

## What Happens During Bootstrap

During bootstrap, the system:

- Runs Proxmox auto installation
- Partitions disks
- Creates BTRFS subvolumes
- Configures Proxmox storage
- Creates initial VM templates
- Creates the IaC controller VM
