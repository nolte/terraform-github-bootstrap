# Provision the per-repository PORTFOLIO_APP_ID variable and
# PORTFOLIO_APP_PRIVATE_KEY secret on every consumer repository,
# using the shared module from nolte/gh-plumbing.
#
# The module is pinned to `?ref=develop` because the module itself
# only landed after the v1.1.18 release tag. Repin to the next tagged
# release once it ships (search for the ref string below).
# The corresponding tflint rule `terraform_module_pinned_source` is
# disabled in `.tflint.hcl` until that repin happens.
module "portfolio_app" {
  source = "github.com/nolte/gh-plumbing//terraform/portfolio-app?ref=develop"

  # User mode — `nolte` is a personal user account, not an org.
  user = var.owner

  app_id          = var.app_id
  app_slug        = var.app_slug
  app_private_key = var.app_private_key

  consumer_repositories = var.consumer_repositories

  # Variable + secret only. Keep this `false`: the module refuses the
  # branch-protection bypass in user mode at plan time. The App bypass
  # lives on the rulesets in `terraform/repos` instead
  # (`bypass_portfolio_app = true` on a repo).
  enable_branch_bypass = var.enable_branch_bypass
}
