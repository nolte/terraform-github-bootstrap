---
artifact-type: issue-orchestration-analysis
repo: "nolte/terraform-github-bootstrap"
issue: "22"
classification: "infra"
secondary-classes: ["security"]
route: "direct"
status: approved
created: "2026-12-22"
---

# Issue Orchestration — Pre-analysis

## Issue metadata

- **Repository**: nolte/terraform-github-bootstrap
- **Issue**: #22 — ci: install Vale through nolte/gh-plumbing/actions/setup-vale
- **URL**: https://github.com/nolte/terraform-github-bootstrap/issues/22
- **Labels**: none
- **Linked items**: nolte/gh-plumbing#488 (merged as `f4f1d99a3e1ec1769b31058d8d5d5d4567490896`)
- **Prior art checked**: no comments, no linking PR (`gh pr list --search "22 in:body"` returned only unrelated Renovate PRs #26, #30); no `project/requirements/`; open PRs: #32 (vale-style bump) only.
- **Working copy**: `~/repos/.worktrees/terraform-github-bootstrap/issue-22-setup-vale` on `ci/22-setup-vale-action` off `origin/develop` @ 908509f; detect=200 (no `worktree:add` target in `Taskfile.yml`); created via fallback `git worktree add -b`; ignore check `git check-ignore -q` on this path: ignored=1
- **Trust**: issue author `nolte` is the repository owner (trusted); no comments.
- **Requirements gate**: no requirement artefact exists. The issue carries an explicit three-item to-do list from the repository owner; an operator override in place of `requirements-elicit` is requested at the single gate.

## Classification

- **Primary class**: infra
- **Secondary class(es)**: security (supply-chain hardening of a CI install step; no exploitable defect reported)
- **Rationale**: Changes how CI installs a build tool; no product behaviour, no red run. Not the `workflow-health-triage` short-circuit, which is for failing runs.
- **Asserted cause verified**: confirmed — `.github/workflows/ci.yaml:36-47` downloads `vale_${VALE_VERSION}_checksums.txt` at run time from the same release as the asset and unpacks with `sudo tar`; no checksum is committed (established: file read on `origin/develop`).

## Scope

- **In scope**: `.vale-version` (3.15.2 + SHA-256); replace the inline install step by the digest-pinned action; a check that `.tool-versions` and `.vale-version` agree, in the static gate.
- **Out of scope**:
  - Bumping the other `nolte/gh-plumbing` pins from `v1.1.26`. Established: `f4f1d99` is first contained in `v2.4.0` (`gh api compare`: v2.3.1 behind, v2.4.0 ahead), so the action pin necessarily points past the repo's current gh-plumbing tag. The major bump of the reusable workflows and the Renovate preset is its own change.
  - A local Renovate custom manager for `VALE_VERSION`. Established: the shared preset carries it from `v2.4.0` on, not at the pinned `#v1.1.26`. It arrives with the preset bump; duplicating it locally would have to be removed again. Until then a Vale bump is manual, and the sync check makes a one-sided bump red.
  - Pinning the other actions in `ci.yaml` (`actions/checkout@v4` …) by digest.

## Route

- **Decision**: direct
- **Rationale**: one coherent outcome, one PR strand, no roadmap item.

## Work packages

### P1 — Committed Vale pin and action-based install

- **Problem statement**: CI verifies the Vale archive against a checksum fetched at run time from the same release (hypothesis verified above).
- **Acceptance criteria**:
  - `.vale-version` holds `VALE_VERSION=3.15.2` and `VALE_SHA256=fc72e64454d6bd7af91905d4faebbf411bae3eec17bb572f4101311212bc0d9e  vale_3.15.2_Linux_64-bit.tar.gz` (established: Linux_64-bit line of the v3.15.2 release checksum file, fetched 2026-12-22; P1 additionally hashes the downloaded asset itself and compares).
  - `ci.yaml` has no inline curl/`sudo tar` install; it uses `nolte/gh-plumbing/actions/setup-vale@f4f1d99a3e1ec1769b31058d8d5d5d4567490896` after checkout and before `task lint`.
  - The CI run on the PR shows the action step green and `task lint` (Vale hook) green.
- **Touched files / artifacts**: `.vale-version` (new), `.github/workflows/ci.yaml`
- **Specialist**: `nolte-shared:cicd-pipeline-design` (description: designs and writes the pipeline/workflows)
- **Depends on**: none

### P2 — Keep `.tool-versions` and `.vale-version` in step

- **Problem statement**: two files now pin Vale; they can drift silently (local vs CI alerts differ).
- **Acceptance criteria**:
  - A local pre-commit hook (runs in `task lint`, hence in CI) exits non-zero when the `vale` line of `.tool-versions` differs from `VALE_VERSION`, or when the `VALE_SHA256` line names another version; exits 0 on the committed state.
  - Proven by running the check against the committed files (pass) and against a temp copy with a mismatched version (fail).
  - `CLAUDE.md` working conventions name the two files and the check; the stale `v1.1.18` pin note is not touched.
- **Touched files / artifacts**: `scripts/check-vale-version.sh` (new), `.pre-commit-config.yaml`, `CLAUDE.md`
- **Specialist**: no matching specialised agent — generalist remediation (a small shell check; gh-plumbing's `scripts/vale_version.py` is the model, not importable: gh-plumbing ships no `.pre-commit-hooks.yaml`, established via `gh api` 404)
- **Depends on**: P1

## Existing installations / upgrade / rollback

not applicable — the repository ships no deployable artefact (Terraform configuration applied locally; the change touches CI only).

## Dependency ordering

P1 → P2

## Risks

- **Action pin outside Renovate's tag tracking**: a bare commit digest that is not a tag commit won't be bumped by the `gh-plumbing` group. Mitigation: use the issue's digest as written; revisit with the gh-plumbing major bump (tag-commented digest then).
- **Vale 3.15.2 vs action**: the action was written against 3.32.0. Mitigation: the PR's own CI run installs 3.15.2 through the action; red there blocks the merge.
- **Security-sensitive path** (`.github/workflows/`): the pre-PR diff review is briefed for security.

## Open questions

none

## Findings

| Finding | Source | Outcome | Reproduction | Issue |
|---|---|---|---|---|

## Dispatch log
2026-12-22 P1 dispatched to nolte-shared:cicd-pipeline-design — `.vale-version` added, inline install replaced by the digest-pinned action; hypothesis confirmed, not refuted. Asset hash re-measured (`sha256sum` of the downloaded archive = committed value); the action's `setup-vale.sh` at f4f1d99 run locally against the file: `result=installed`, `vale-version=3.15.2`.
2026-12-22 P2 generalist remediation — `scripts/check-vale-version.sh` + pre-commit hook + CLAUDE.md line; passes on the committed state, exits 1 on four mutated copies (tool-versions drift, checksum for another version, missing file, stray line).

## Findings (recorded)

| Finding | Source | Outcome | Reproduction | Issue |
|---|---|---|---|---|
| no blocking findings (0 critical, 0 warning) | diff review @ 1357ed1 (nolte-shared:cicd-pipeline-reviewer, security-briefed, read from worktree files) | — | — | — |
| executable bit of the new script unverified by the reviewer | diff review @ 1357ed1 | dismissed | `git ls-files -s scripts/check-vale-version.sh` → mode 100755 | — |
| pin the v2.4.0 tag commit with `# v2.4.0` instead of the #488 merge commit | diff review @ 1357ed1 | dismissed — operator chose the issue's digest at the single gate (alternative was offered) | — | — |
| `terraform_fmt` / `terraform_validate` red locally | verification pass | dismissed — terraform 1.17.3 not installed via asdf on this machine; diff touches no `.tf`; CI on the PR is the proof | `task lint` | — |
| `/.resume/` is not in `.gitignore` | verification pass | not fixed (unrelated to the issue), reported to the operator | `git check-ignore -q .resume/x; echo $?` → 1 | — |
