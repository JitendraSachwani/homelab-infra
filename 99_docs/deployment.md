# Deployment Guide

Production deployments run from the **IaC controller VM** (`iac@10.0.1.1`) using [`90_scripts/deploy_prod.sh`](../90_scripts/deploy_prod.sh), symlinked at `/usr/local/bin/deploy_prod` by the `iac_controller` Ansible role.

---

## Architecture

```text
GitHub (push to master)
  └─▶ Self-hosted runner ([self-hosted, linux, prod])
        ├─ 1. validate        (terraform init/fmt/validate on runner)
        ├─ 2. terraform       (SSH forced command → terraform-plan, terraform-apply)
        └─ 3. ansible_deploy  (SSH forced command → ansible-deploy)
              └─▶ IaC controller (iac@10.0.1.1, /opt/homelab-infra)
                    └─▶ deploy_prod.sh (CI_MODE=true)
```

### SSH Trigger Mechanism

The `ci_runner` role generates `/home/ci-runner/.ssh/iac_deploy` (ed25519) and authorizes it for user `iac` on the IaC controller with a forced command and forwarding disabled:

```text
command="CI_MODE=true /usr/local/bin/deploy_prod",no-port-forwarding,no-agent-forwarding,no-X11-forwarding
```

When CI invokes `ssh iac@10.0.1.1 <phase> <commit_sha>`, the controller parses `<phase>` and `<commit_sha>` from `SSH_ORIGINAL_COMMAND`. Only the allowed phases are accepted.

---

## CI/CD Pipeline

Defined in [`.github/workflows/ci_deploy.yml`](../.github/workflows/ci_deploy.yml), running on `[self-hosted, linux, prod]` with concurrency group `homelab-prod-deploy` (`cancel-in-progress: false`).

| Job              | Runs On                                    | What It Does                                                                      |
| ---------------- | ------------------------------------------ | --------------------------------------------------------------------------------- |
| `validate`       | `push`, `workflow_dispatch`, same-repo `PR`| Runs `terraform init -backend=false`, `fmt -check -recursive`, and `validate`     |
| `terraform`      | `push` to `master`, `workflow_dispatch`    | Runs `terraform-plan <sha>` then `terraform-apply <sha>` on the IaC controller    |
| `ansible_deploy` | `push` to `master`, `workflow_dispatch`    | Runs `ansible-deploy <sha>` on the IaC controller (generates inventory + applies) |

> **Note:** When triggering manually via `workflow_dispatch`, select `master` (or a commit already on `origin/master`), since `deploy_prod.sh` rejects commits not on `origin/master`.

---

## Deploy Phases

Both CI and manual runs execute the same phases in [`90_scripts/deploy_prod.sh`](../90_scripts/deploy_prod.sh):

| Phase             | Behavior                                                                                                   |
| ----------------- | ---------------------------------------------------------------------------------------------------------- |
| `all`             | Default for manual runs. Executes `terraform-plan`, `terraform-apply`, and `ansible-deploy` in sequence.   |
| `terraform-plan`  | Runs `terraform init -input=false`, `validate`, creates `tfplan`, and records `HEAD` in `tfplan.commit`.   |
| `terraform-apply` | Verifies `tfplan.commit` matches `HEAD`, applies with `-lock-timeout=300s`, and regenerates the inventory. |
| `ansible-deploy`  | Runs `90_scripts/generate_inventory.sh`, then runs `20_ansible/playbooks/homelab.yml`.                     |

Before running any phase, the script ensures:

- `/opt/homelab-infra` is a valid Git repo.
- `keys/admin_ssh_key.pub` exists.
- `keys/iac_ssh_key` exists (generates an ed25519 pair if missing) with mode `0600`.
- `10_terraform/envs/prod/ssh_keys.auto.tfvars` is written from the public keys.

---

## Manual Deployment

Run from the IaC controller at `/opt/homelab-infra`:

```bash
./90_scripts/deploy_prod.sh [all|terraform-plan|terraform-apply|ansible-deploy]
```

Manual safety guards (when `CI_MODE` is not `true`):

- Must be on branch `master`.
- Git working tree must be clean (no uncommitted changes).
- Prompts for explicit confirmation (`Type 'deploy_prod' to continue:`).

CI mode (`CI_MODE=true`) instead:

- Skips the dirty-tree check and interactive prompt.
- Fetches `origin`, requires an explicit commit SHA that is an ancestor of `origin/master`, and checks it out detached before running the requested phase.

---

## Common Issues

- **`Terraform plan was created for commit '...', but current commit is '...'`**
  Re-run `terraform-plan` before `terraform-apply`; plans are tied to the commit recorded in `tfplan.commit`.
- **`Missing admin SSH public key`**
  Ensure `keys/admin_ssh_key.pub` is present on the IaC controller at `/opt/homelab-infra/keys/admin_ssh_key.pub`.
- **`Commit '...' is not on origin/master`**
  CI only deploys commits merged/pushed to `origin/master`.
- **Terraform formatting failure in CI**
  Run `terraform fmt -recursive` under `10_terraform/envs/prod` and push the fix.
