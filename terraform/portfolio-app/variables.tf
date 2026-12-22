variable "owner" {
  description = "GitHub user account that owns the consumer repositories. Passed through to the gh-plumbing portfolio-app module as `user` (user mode)."
  type        = string
  default     = "nolte"
}

variable "app_id" {
  description = "Numeric ID of the portfolio GitHub App. Set via TF_VAR_app_id (typically `gopass show -o internet/github.com/nolte/apps/<app>/appid`)."
  type        = string
}

variable "app_slug" {
  description = "Slug of the portfolio GitHub App (the path segment after `/apps/`). Set via TF_VAR_app_slug (typically `gopass show -o internet/github.com/nolte/apps/<app>/slug`); the default below matches the nolte-managed App."
  type        = string
  default     = "nolte-portfolio-app"
}

variable "app_private_key" {
  description = "PEM-encoded private key for the portfolio GitHub App. Set via TF_VAR_app_private_key (typically `gopass show -o internet/github.com/nolte/apps/<app>/private_key`). Marked sensitive."
  type        = string
  sensitive   = true
}

variable "consumer_repositories" {
  description = "Repositories on the nolte account that consume the portfolio App. Each entry receives a repo-scoped PORTFOLIO_APP_ID variable and a PORTFOLIO_APP_PRIVATE_KEY secret."
  type        = list(string)
  default = [
    "terraform-github-bootstrap",
    "gh-plumbing",
    "claude-shared",
  ]
}

variable "enable_branch_bypass" {
  description = "Passthrough to the module's branch-protection bypass. Keep `false`: the module refuses `true` in user mode at plan time, and this root module always runs in user mode. The App bypass lives on the rulesets in `terraform/repos` instead (`bypass_portfolio_app = true` on a repo)."
  type        = bool
  default     = false
}
