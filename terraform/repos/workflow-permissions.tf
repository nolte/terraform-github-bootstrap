# Default GITHUB_TOKEN permissions for workflows that declare none themselves.
#
# Source of truth:
#   https://registry.terraform.io/providers/integrations/github/latest/docs/resources/workflow_repository_permissions

resource "github_workflow_repository_permissions" "managed" {
  # Archived repositories are read-only on GitHub.
  for_each = { for name, cfg in var.repositories : name => cfg if !cfg.archived }

  repository                       = github_repository.managed[each.key].name
  default_workflow_permissions     = each.value.default_workflow_permissions
  can_approve_pull_request_reviews = each.value.actions_can_approve_pull_requests
}
