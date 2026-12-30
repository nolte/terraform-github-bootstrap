# terraform-github-bootstrap

Manage parts of the [`nolte`](https://github.com/nolte) GitHub user account as Terraform code.

## Scope

This repository owns:

- **Repository inventory**: which repositories exist on `nolte`, their description, topics, visibility, `has_issues` / `has_wiki` / `has_projects` flags.
- **Per-repository rulesets**: modern branch-protection via `github_repository_ruleset`, including the bypass actor a repo's release automation needs when its ruleset protects the branch the portfolio App pushes to.
- **Secret scanning and workflow token defaults**: secret scanning and push protection are on for every public, non-archived repo. `default_workflow_permissions` (default `read`) and `actions_can_approve_pull_requests` (default `false`) set what `GITHUB_TOKEN` may do in workflows that declare no `permissions:`, and whether workflows may open or approve pull requests. The first apply for a repo overwrites its live values, so check them before: `gh api repos/<owner>/<repo>/actions/permissions/workflow`.
- **Portfolio App footprint**: per-repo `PORTFOLIO_APP_ID` variable and `PORTFOLIO_APP_PRIVATE_KEY` secret on consumer repos (see [Portfolio App](portfolio-app.md)).
- **Portfolio Ops wiring**: Actions variables and secrets for the `gh-portfolio-ops` automation repo, starting with the PR merge-queue board (see [Portfolio Ops](portfolio-ops.md)).
- **Docker Hub pull credentials**: `dockerhub_pull_credentials = true` on a repo in `terraform/repos` adds the `DOCKERHUB_USERNAME` variable and `DOCKERHUB_TOKEN` secret in the same apply, avoiding anonymous rate limits in CI. Mint the access token in Docker Hub (UI-only, "Public Repo Read-only" suffices), then `source scripts/dockerhub-env.sh` (values from env `DOCKERHUB_USERNAME`/`DOCKERHUB_TOKEN` or gopass (token: `internet/hub.docker.com/token/github-read-only`, username: `internet/hub.docker.com/username`)) before `task tf:plan` / `task tf:apply`.
- **System image signing key**: `system_image_signing = true` on a repo in `terraform/repos` adds the `SYSTEM_IMAGE_SIGNING_KEY` and `SYSTEM_IMAGE_SIGNING_PASSPHRASE` secrets and the `SYSTEM_IMAGE_SIGNING_PUBLIC_KEY` variable, so every repo that publishes a bootc system image signs with the same Sigstore key. The key is created once outside Terraform and loaded from gopass via `source scripts/system-image-signing-env.sh`; the public key is published in `nolte/gh-plumbing` at `keys/system-image.pub`, where consumer builds fetch it from a pinned tag (see [System Image Signing](system-image-signing.md)).

Per-repository configuration that Probot already handles well (labels, merge strategy, classic branch protection, release-drafter, boring-cyborg) stays in [`nolte/gh-plumbing`](https://github.com/nolte/gh-plumbing) via the Probot Settings app.

`nolte` is a personal user account, not an organisation. Org-only concerns (teams, org settings, organisation-wide rulesets) are out of scope.

## Layout

```text
terraform/
  repos/                # repository inventory + per-repo rulesets
  portfolio-app/        # per-repo Portfolio App credentials (variable + secret)
  portfolio-ops/        # gh-portfolio-ops automation wiring (merge-queue board)
```

See the repository [`README.md`](https://github.com/nolte/terraform-github-bootstrap#readme) for command entry points.
