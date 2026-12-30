variable "owner" {
  description = "GitHub account login (user) this module manages."
  type        = string
  default     = "nolte"
}

variable "portfolio_app_id" {
  description = <<-EOT
    Numeric ID of the portfolio GitHub App, used as the `Integration` bypass
    actor for every ruleset that sets `bypass_portfolio_app = true`.

    Required only when at least one ruleset opts into the bypass — otherwise
    leave it null. The App ID is a non-secret identifier (unlike the App's
    private key, which never leaves gopass), but keep it out of committed
    files anyway: put it in the git-ignored `terraform.tfvars`, or source it
    per session from gopass via the shared env loader, which exports it
    alongside the portfolio-app credentials:

      source scripts/portfolio-app-env.sh   # exports TF_VAR_portfolio_app_id
  EOT

  type    = number
  default = null
}

variable "repositories" {
  description = <<-EOT
    Repositories managed by Terraform. Each entry produces a github_repository
    plus a default github_repository_ruleset (when `ruleset` is non-null).

    Per-repo settings (labels, merge strategies, branch protections, …) remain
    owned by nolte/gh-plumbing via the Probot Settings App's `_extends`. The
    keys exposed here intentionally stay slim and only cover what the GitHub
    Terraform provider does better than Probot — repository inventory itself
    plus modern repository rulesets — and fields Probot does not declare, such
    as native auto-merge (`allow_auto_merge`).
  EOT

  type = map(object({
    # NOTE: `homepage_url` and `topics` are deliberately absent — `.github/settings.yml`
    # (Probot Settings) is the leading system for those. The github_repository
    # resource ignore_changes them so Terraform never reconciles them.
    description  = optional(string)
    visibility   = optional(string, "public") # public | private
    is_template  = optional(bool, false)
    archived     = optional(bool, false)
    has_issues   = optional(bool, true)
    has_projects = optional(bool, true)
    has_wiki     = optional(bool, false)
    auto_init    = optional(bool, false)

    # Native GitHub auto-merge. Terraform-owned (Probot does not set it);
    # on by default for every managed repository. Ignored for archived repos.
    # Set to false for a private repo on a GitHub Free plan, where auto-merge
    # is unavailable and `true` would never converge.
    allow_auto_merge = optional(bool, true)

    # Default GITHUB_TOKEN permissions (workflow-permissions.tf): read | write.
    # Set "write" only while a workflow in the repo still relies on the default
    # instead of declaring its own `permissions:`.
    default_workflow_permissions = optional(string, "read")

    # "Allow GitHub Actions to create and approve pull requests". Needed when a
    # workflow opens pull requests with GITHUB_TOKEN.
    actions_can_approve_pull_requests = optional(bool, false)

    # Provision DOCKERHUB_USERNAME (variable) + DOCKERHUB_TOKEN (secret) so CI
    # pulls from Docker Hub authenticated. Needs var.dockerhub_username/token.
    dockerhub_pull_credentials = optional(bool, false)

    # Provision SYSTEM_IMAGE_SIGNING_KEY + SYSTEM_IMAGE_SIGNING_PASSPHRASE
    # (secrets) and SYSTEM_IMAGE_SIGNING_PUBLIC_KEY (variable) so CI signs
    # bootable system images with the shared Sigstore key. See
    # system-image-signing.tf. Needs var.system_image_signing_{key,passphrase,public_key}.
    system_image_signing = optional(bool, false)

    # GitHub Pages — optional, off unless `enabled = true`. See pages.tf.
    #   build_type = "workflow": Pages served by a GitHub Actions deploy
    #                (actions/deploy-pages); no branch involved.
    #   build_type = "legacy":   "Deploy from a branch" — `branch` + `path`.
    #                Only applied once `branch` exists in the repo; until then
    #                the plan shows a `pages_branch_exists` check warning.
    # Turning `enabled` off (or removing the block) DISABLES Pages on GitHub.
    pages = optional(object({
      enabled    = optional(bool, false)
      build_type = optional(string, "workflow") # workflow | legacy
      branch     = optional(string, "gh-pages")
      path       = optional(string, "/") # / | /docs
      cname      = optional(string)
    }))

    # Default branch — the Probot Settings App also writes this; Terraform
    # only sets it when explicitly given here, otherwise the field is left
    # to the existing repo state.
    default_branch = optional(string)

    # Per-repo ruleset. Set to null to opt out (e.g. for archived repos).
    ruleset = optional(object({
      enforcement                     = optional(string, "active") # active | evaluate | disabled
      target                          = optional(string, "branch") # branch | tag | push
      include_refs                    = optional(list(string), ["refs/heads/develop", "refs/heads/main", "refs/heads/master"])
      require_pull_request            = optional(bool, true)
      required_approving_review_count = optional(number, 0)
      require_status_checks_to_pass   = optional(bool, false)
      required_status_checks          = optional(list(string), [])
      require_linear_history          = optional(bool, true)
      require_signed_commits          = optional(bool, false)
      block_force_pushes              = optional(bool, true)
      block_deletions                 = optional(bool, true)

      # Grant the portfolio GitHub App an `always` bypass on this ruleset.
      #
      # Required for every repo whose release automation pushes the
      # `chore(release): <tag>` commit straight to a PROTECTED branch with the
      # App token, or cascades the release tag into master/main
      # (reusable-release-publish + reusable-release-cd-refresh-master). Without
      # the bypass, a ruleset that carries `require_pull_request = true` or
      # required status checks on that branch blocks the App push and the release
      # fails. The alternative shape — protect `develop` only and keep
      # `require_pull_request = false` (gh-plumbing, kamerplanter) — needs no
      # bypass because the ruleset never stands in the App's way.
      #
      # The App ID itself comes from `var.portfolio_app_id`, never from here.
      bypass_portfolio_app = optional(bool, false)
    }))
  }))

  default = {}

  validation {
    condition = alltrue([
      for name, repo in var.repositories :
      repo.pages == null ? true : (
        contains(["workflow", "legacy"], repo.pages.build_type) &&
        contains(["/", "/docs"], repo.pages.path)
      )
    ])
    error_message = "pages.build_type must be \"workflow\" or \"legacy\", pages.path must be \"/\" or \"/docs\"."
  }

  validation {
    condition = alltrue([
      for name, repo in var.repositories :
      !(try(repo.pages.enabled, false) && repo.archived)
    ])
    error_message = "pages.enabled = true is not possible on an archived repository (read-only)."
  }

  validation {
    condition = alltrue([
      for name, repo in var.repositories :
      contains(["read", "write"], repo.default_workflow_permissions)
    ])
    error_message = "default_workflow_permissions must be \"read\" or \"write\"."
  }
}

variable "dockerhub_username" {
  description = "Docker Hub account name for repos with `dockerhub_pull_credentials = true`. Required only then. Set via `source scripts/dockerhub-env.sh` (TF_VAR_dockerhub_username from env DOCKERHUB_USERNAME or gopass)."
  type        = string
  default     = null
}

variable "dockerhub_token" {
  description = "Docker Hub access token for repos with `dockerhub_pull_credentials = true`. Required only then. Set via `source scripts/dockerhub-env.sh` (TF_VAR_dockerhub_token from env DOCKERHUB_TOKEN or gopass). Marked sensitive."
  type        = string
  default     = null
  sensitive   = true
}

variable "system_image_signing_key" {
  description = "Encrypted Sigstore/cosign private key (PEM: `ENCRYPTED SIGSTORE PRIVATE KEY` from `skopeo generate-sigstore-key`, or `ENCRYPTED COSIGN PRIVATE KEY` from `cosign generate-key-pair`) for repos with `system_image_signing = true`. Required only then. Set via `source scripts/system-image-signing-env.sh` (TF_VAR_system_image_signing_key from env SYSTEM_IMAGE_SIGNING_KEY or gopass). Marked sensitive."
  type        = string
  default     = null
  sensitive   = true
}

variable "system_image_signing_passphrase" {
  description = "Passphrase of the encrypted Sigstore/cosign private key for repos with `system_image_signing = true`. Required only then. Set via `source scripts/system-image-signing-env.sh` (TF_VAR_system_image_signing_passphrase from env SYSTEM_IMAGE_SIGNING_PASSPHRASE or gopass). Marked sensitive."
  type        = string
  default     = null
  sensitive   = true
}

variable "system_image_signing_public_key" {
  description = "Sigstore public key (PEM) matching var.system_image_signing_key, for repos with `system_image_signing = true`. Required only then; not a secret. Set via `source scripts/system-image-signing-env.sh` (TF_VAR_system_image_signing_public_key from env SYSTEM_IMAGE_SIGNING_PUBLIC_KEY or gopass)."
  type        = string
  default     = null
}
