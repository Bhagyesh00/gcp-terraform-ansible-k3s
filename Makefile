TF := terraform -chdir=terraform

.PHONY: init fmt validate

# Usage: make init BUCKET=YOUR-PROJECT-ID-tfstate
init:
	@test -n "$(BUCKET)" || (echo "Usage: make init BUCKET=your-state-bucket" && exit 1)
	$(TF) init -backend-config="bucket=$(BUCKET)"

fmt:
	$(TF) fmt -recursive

validate:
	$(TF) validate
