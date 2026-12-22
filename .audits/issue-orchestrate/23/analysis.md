---
artifact-type: issue-orchestration-analysis
repo: "nolte/terraform-github-bootstrap"
issue: "23"
classification: "docs"
secondary-classes: ["infra"]
route: "direct"
status: approved
created: "2026-12-22"
---

# Issue Orchestration — Pre-analysis

## Issue metadata

- **Repository**: nolte/terraform-github-bootstrap
- **Issue**: #23 — portfolio-app: drop the stale Phase-2 enable_branch_bypass hints and check the plan after gh-plumbing #509/#510
- **URL**: https://github.com/nolte/terraform-github-bootstrap/issues/23
- **Labels**: project-config, docs
- **Linked items**: nolte/gh-plumbing#499, #509, #510 (all MERGED — established: `gh pr view`, merged 2026-11-18 / 2026-11-21)
- **Prior art checked**: no open PR references #23 (`gh pr list --search`); no `project/requirements/`, `project/features/`, `project/roadmap.md` in this repo
- **Working copy**: `/home/nolte/repos/.worktrees/terraform-github-bootstrap/issue-23`; detect=200 (no `worktree:add` target in Taskfile.yml); created via fallback `git worktree add -b docs/23-portfolio-app-bypass-hints`; ignore check `git check-ignore -q` on this path: ignored=1
- **Requirements gate**: no requirement artefact; the issue is authored by the repository owner (trusted) and carries explicit acceptance criteria. Operator override requested at the single gate.

## Classification

- **Primary class**: docs
- **Secondary class(es)**: infra (plan check of a Terraform root module; not CI)
- **Rationale**: the tracked change corrects stale comments, variable descriptions and an example file; no behaviour changes.
- **Asserted cause verified**: confirmed.
  - Stale hints exist at `terraform/portfolio-app/main.tf:22-23`, `variables.tf:35`, `terraform.example.tfvars:13,22` (established: grep).
  - Upstream module on `develop` refuses `enable_branch_bypass = true` in user mode and needs `app_node_id` (established: `main.tf` preconditions in `terraform_data.owner_check`, read via `gh api`), uses `value` on `github_actions_secret`, floor `~> 6.12` (established: `versions.tf`).
  - Local lockfile pins provider 6.12.1 with constraints `~> 6.4, ~> 6.6` (established: `.terraform.lock.hcl`).
  - **Divergence from the issue text**: the local state holds **54** consumer repositories, not the three defaults (established: `jq` over `terraform.tfstate`, serial 139, applied 2026-12-22 with the cached pre-#509 module — `plaintext_value` occurs twice in the cached module's `main.tf`). The expected plan is therefore up to 54 in-place secret updates.
  - Unestablished: the actual plan result after `init -upgrade`. Settled by P2.

## Scope

- **In scope**: rewrite the three hints to name the ruleset bypass in `terraform/repos` (`bypass_portfolio_app = true`); the same stale "Phase 2" wording in `terraform/portfolio-app/outputs.tf:27` and `CLAUDE.md:51` (small related findings, same class); `init -upgrade` + plan, recorded in the PR; lockfile update if `init -upgrade` changes it.
- **Out of scope**: `terraform apply` (human-gated, account owner only — CLAUDE.md); removing `app_slug` / `TF_VAR_app_slug` (issue marks it optional, "later"); repinning the module off `?ref=develop`.

## Route

- **Decision**: direct
- **Rationale**: one coherent outcome, a single PR strand, no roadmap item.

## Work packages

### P1 — Point the stale Phase-2 hints at the ruleset bypass

- **Problem statement**: three files (plus `outputs.tf:27`, `CLAUDE.md:51`) describe flipping `enable_branch_bypass = true` as a next step that the module refuses in user mode.
- **Acceptance criteria**: `grep -rn "Phase 2" terraform/portfolio-app CLAUDE.md` returns nothing suggesting the flip; each of the three files names the ruleset bypass in `terraform/repos`; the `enable_branch_bypass` variable passthrough is unchanged; `task lint` and `task test` pass.
- **Touched files / artifacts**: `terraform/portfolio-app/{main.tf,variables.tf,terraform.example.tfvars,outputs.tf}`, `CLAUDE.md`
- **Specialist**: no matching specialised agent — generalist remediation (comment/description edits in Terraform; no catalog entry owns Terraform authoring)
- **Depends on**: none

### P2 — Plan check after gh-plumbing #509/#510

- **Problem statement**: the module change reaches this root at the next `init -upgrade`; the plan must show in-place secret updates only.
- **Acceptance criteria**: `terraform init -upgrade` succeeds in the worktree; a plan against the existing local state (read via `-state=<primary>/terraform/portfolio-app/terraform.tfstate -lock=false`, never written) shows 0 to add, 0 to destroy, no replace; the summary is recorded in the PR. A changed `.terraform.lock.hcl` is committed.
- **Touched files / artifacts**: `terraform/portfolio-app/.terraform.lock.hcl` (if changed)
- **Specialist**: no matching specialised agent — generalist remediation
- **Depends on**: P1 (same branch; plan runs on the final config)

## Existing installations / upgrade / rollback

not applicable — the repository ships no deployable artefact (Terraform configuration applied locally by the account owner).

## Dependency ordering

P1 → P2

## Risks

- The plan needs gopass (App credentials) and reads the private key into process env only; nothing is written to disk. If gopass is locked, P2 halts and the plan command is handed to the operator.
- Plan output marks the secret `(sensitive value)`; only the summary and resource addresses go into the PR.
- The plan must not touch the primary checkout's state: `plan` without `-out` and with `-lock=false` writes nothing.
- `CLAUDE.md` wording change is descriptive only.

## Open questions

- none blocking. The apply after the merge stays with the operator.

## Findings

| Finding | Source | Outcome | Reproduction | Issue |
|---|---|---|---|---|

## Dispatch log
