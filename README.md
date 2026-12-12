# gcp-terraform-ansible-k3s

Demo / learning project. Terraform builds a small, locked-down Google Cloud setup and Ansible turns the VM into a k3s cluster. It contains no company code.

Status: checked locally with the linters, a plan against a mock provider, and an Ansible run on a local container. Not applied to a real Google Cloud project yet. See [What was tested](#what-was-tested).

## What it shows

- Terraform: custom VPC and subnet, firewall rules (SSH and 6443 from my IP only, internal traffic inside the subnet), service account with least-privilege IAM roles, Compute Engine VM (Ubuntu 24.04 LTS, Shielded VM, project-wide SSH keys blocked), Artifact Registry
- A Terraform module, variables with validation, outputs, labels, remote state in a GCS bucket with a partial backend config (no project id in the code)
- GitHub Actions: fmt, validate, tflint, ansible-lint and shellcheck on every pull request that changes the Terraform, Ansible, scripts, Makefile or workflow files. A plan job with Workload Identity Federation (no JSON keys) runs once the repository variables are set
- Ansible: inventory from Terraform output, VM hardening (updates, unattended-upgrades, sshd, fail2ban), k3s install with a pinned version, kubeconfig fetch

## Flow

terraform plan -> terraform apply -> VPC, firewall, VM -> ansible -> k3s ready -> kubeconfig on my laptop

## Layout

```text
.github/workflows/terraform.yml   checks job (always) and plan job (needs GCP setup)
terraform/
  versions.tf                     provider and GCS backend (partial config)
  variables.tf
  main.tf                         network module, service account, VM
  artifact-registry.tf
  outputs.tf
  terraform.tfvars.example
  .tflint.hcl
  .terraform.lock.hcl             provider versions and checksums
  modules/network/                VPC, subnet, firewall rules
ansible/
  .ansible-lint                   lint profile (production)
  ansible.cfg
  site.yml
  roles/harden/                   updates, sshd, fail2ban
  roles/k3s/                      install, wait for Ready, fetch kubeconfig
scripts/make-inventory.sh         ansible/inventory.ini from terraform output
Makefile
```

## One-time setup

Replace YOUR-PROJECT-ID, PROJECT_NUMBER and the repository name with your own values. Never create a service account JSON key.

1. Create a Google Cloud project and set a budget alert first (Billing > Budgets and alerts, a small amount, alerts at 50, 90 and 100 percent). A budget alert only warns. It does not stop spending.
2. Log in with gcloud, pick the project, and note its project number (PROJECT_NUMBER below):

   ```bash
   gcloud auth login
   gcloud config set project YOUR-PROJECT-ID
   gcloud projects describe YOUR-PROJECT-ID --format="value(projectNumber)"
   ```

3. Enable the APIs. A new project has them all off. Run it once per project:

   ```bash
   gcloud services enable compute.googleapis.com iam.googleapis.com \
     iamcredentials.googleapis.com sts.googleapis.com \
     cloudresourcemanager.googleapis.com artifactregistry.googleapis.com
   ```

4. Create the state bucket once, with versioning:

   ```bash
   gcloud storage buckets create gs://YOUR-PROJECT-ID-tfstate \
     --location=asia-south1 --uniform-bucket-level-access
   gcloud storage buckets update gs://YOUR-PROJECT-ID-tfstate --versioning
   ```

5. Log in for local use (no key file): `gcloud auth application-default login`
6. Copy `terraform/terraform.tfvars.example` to `terraform/terraform.tfvars` and fill in `project_id`, `my_ip_cidr` (your public IP as /32) and the SSH key path. The file is ignored by git.
7. Workload Identity Federation for the plan job. Only this repository may use it:

   ```bash
   # A pool and a GitHub provider that trusts only this repository
   gcloud iam workload-identity-pools create github \
     --location=global --display-name="GitHub Actions"

   gcloud iam workload-identity-pools providers create-oidc github \
     --location=global --workload-identity-pool=github \
     --issuer-uri="https://token.actions.githubusercontent.com" \
     --attribute-mapping="google.subject=assertion.sub,attribute.repository=assertion.repository" \
     --attribute-condition="assertion.repository=='YOUR-GITHUB-USER/gcp-terraform-ansible-k3s'"

   # A service account for plan, and its roles
   gcloud iam service-accounts create tf-plan --display-name="Terraform plan from GitHub"

   # viewer reads resources; securityReviewer reads IAM policies.
   # Both are read-only, and broader than plan strictly needs.
   gcloud projects add-iam-policy-binding YOUR-PROJECT-ID \
     --member=serviceAccount:tf-plan@YOUR-PROJECT-ID.iam.gserviceaccount.com \
     --role=roles/viewer
   gcloud projects add-iam-policy-binding YOUR-PROJECT-ID \
     --member=serviceAccount:tf-plan@YOUR-PROJECT-ID.iam.gserviceaccount.com \
     --role=roles/iam.securityReviewer

   # objectAdmin on the state bucket only, so plan can write the state lock
   gcloud storage buckets add-iam-policy-binding gs://YOUR-PROJECT-ID-tfstate \
     --member=serviceAccount:tf-plan@YOUR-PROJECT-ID.iam.gserviceaccount.com \
     --role=roles/storage.objectAdmin

   # Let only that repository use the service account
   gcloud iam service-accounts add-iam-policy-binding \
     tf-plan@YOUR-PROJECT-ID.iam.gserviceaccount.com \
     --role="roles/iam.workloadIdentityUser" \
     --member="principalSet://iam.googleapis.com/projects/PROJECT_NUMBER/locations/global/workloadIdentityPools/github/attribute.repository/YOUR-GITHUB-USER/gcp-terraform-ansible-k3s"
   ```

8. In the GitHub repository, add these Actions variables (Settings > Secrets and variables > Actions > Variables). They are not secret. Add your public IP as /32 as the Actions secret `MY_IP_CIDR` (Secrets tab): anyone can read the plan log of a public repository, and GitHub hides secret values in logs. Until `GCP_WIF_PROVIDER` is set, the plan job is skipped and the checks job still runs.

   | Variable | Value |
   | --- | --- |
   | `GCP_WIF_PROVIDER` | `projects/PROJECT_NUMBER/locations/global/workloadIdentityPools/github/providers/github` |
   | `GCP_SERVICE_ACCOUNT` | `tf-plan@YOUR-PROJECT-ID.iam.gserviceaccount.com` |
   | `GCP_PROJECT_ID` | `YOUR-PROJECT-ID` |
   | `TF_STATE_BUCKET` | `YOUR-PROJECT-ID-tfstate` |

   The plan job makes a throw-away SSH key on each run, so after an apply its plan shows one in-place change to the VM `ssh-keys` metadata. That is expected.

## Run it

```bash
make init BUCKET=YOUR-PROJECT-ID-tfstate   # terraform init with the state bucket
make plan                                  # terraform plan
make apply                                 # terraform apply
make k3s                                   # make the inventory, run ansible
kubectl --kubeconfig kubeconfig get nodes
make destroy                               # always at the end of a session
```

Ansible logs in as `ubuntu` with your default SSH key. If `ssh_public_key_path` points to another key, run `ssh-add` on its private key first.

Other targets: `make fmt`, `make validate`, `make lint` (needs tflint, ansible-lint and shellcheck installed).

The k3s version is pinned in `ansible/roles/k3s/defaults/main.yml` (`k3s_version`). If your home IP changes, update `my_ip_cidr` and apply again.

## Cost

Use the free trial credits and keep the budget alert from step 1.

- Run `make destroy` at the end of every session. A VM left running all month uses credits.
- Check the Compute Engine page in the console after a destroy to confirm nothing is left.
- Never create a service account JSON key.
- Never commit `*.tfstate`, `*.tfvars`, `kubeconfig` or `inventory.ini`. They hold IPs and access details. They are in `.gitignore`.
- Keep port 22 and 6443 open to your IP only.

## What was tested

Local checks on Windows with Docker. There is no Google Cloud project behind them.

- Terraform 1.17.3: `fmt -check`, `init -backend=false` and `validate` are clean, and the lock file matches (google provider 8.12.0)
- tflint 0.66.0 with the google ruleset 0.41.0: no issues
- `terraform test` with a mock google provider (the test file is not in this repo): the plan builds; SSH and 6443 are open only to `my_ip_cidr`; the internal rule covers only the subnet; Shielded VM is on; project-wide SSH keys are blocked; the VM service account has only the log, metric and Artifact Registry read roles. Wide `my_ip_cidr` values such as `0.0.0.0/0` or a `/24` are rejected
- ansible-lint 26.11.1 (production profile) and `ansible-playbook --syntax-check`: clean. shellcheck on `scripts/*.sh`: clean
- `make k3s` against a local Ubuntu 24.04 container with systemd in place of the VM: hardening done, k3s v1.37.3+k3s1 installed, node Ready, kubeconfig written with the target address. A second run changed nothing
- actionlint on `.github/workflows/terraform.yml`: clean

Not tested: `terraform apply` on a real project, a GitHub Actions run (the checks job and the WIF plan job), the GCS backend, and the Ubuntu image booting as a Shielded VM.

## What I learned

- A validation that blocks only `0.0.0.0/0` is not enough: `1.2.3.4/0` opens the same ports to everyone. `my_ip_cidr` now accepts only one IPv4 address as `/32`.
- Ansible `fetch` followed by `replace` on the same file reports a change on every run. Reading with `slurp` and writing once with `copy` makes a second run report `changed=0`.
- In a public repository the GitHub Actions log is public too. A plan prints values such as the allowed IP, so that value is a secret, not a variable.
