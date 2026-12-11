TF := terraform -chdir=terraform

.PHONY: init fmt validate lint plan apply inventory k3s destroy

# Usage: make init BUCKET=YOUR-PROJECT-ID-tfstate
init:
	@test -n "$(BUCKET)" || (echo "Usage: make init BUCKET=your-state-bucket" && exit 1)
	$(TF) init -backend-config="bucket=$(BUCKET)"

fmt:
	$(TF) fmt -recursive

validate:
	$(TF) validate

lint:
	cd terraform && tflint --init && tflint --recursive
	cd ansible && ansible-lint
	shellcheck scripts/*.sh

plan:
	$(TF) plan

apply:
	$(TF) apply

inventory:
	./scripts/make-inventory.sh

# ANSIBLE_CONFIG: Ansible skips ansible.cfg in a world-writable folder (such as /mnt/c in WSL)
k3s: inventory
	cd ansible && ANSIBLE_CONFIG=ansible.cfg ansible-playbook site.yml

# Always run this at the end of a session
destroy:
	$(TF) destroy
