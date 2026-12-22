# AI-USAGE
### `.gitignore`

Claude suggested the root `.gitignore` below to keep secrets, Terraform state and keys out of Git.

```gitignore
# Secrets and environment
.env
.env.*
!.env.example
kubeconfig*

# Keys: only block them at the root and in infra/ (src/ belongs to upstream)
/*.pem
/*.key
infra/**/*.pem
infra/**/*.key

# Terraform state and cache
*.tfstate
*.tfstate.*
terraform.tfstate.d/
.terraform/

# Terraform variables: block all, allow the non-secret ones and the examples
*.tfvars
!dev.tfvars
!prod.tfvars
!*.tfvars.example
*.secrets.tfvars
```

**Changed:** <what and why, or "None">