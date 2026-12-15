#!/usr/bin/env bash
# Source this file before `task tf:plan:portfolio-app` / `tf:apply:portfolio-app`,
# and before `task tf:plan` / `tf:apply` whenever a ruleset in terraform/repos
# sets `bypass_portfolio_app = true` (the repos module reads the same App ID
# as TF_VAR_portfolio_app_id).
#
# Usage:
#   source scripts/portfolio-app-env.sh
#   task tf:plan:portfolio-app
#
# The script reads the portfolio-App credentials from gopass and exports
# them as TF_VAR_* so Terraform picks them up without writing them to
# disk. GITHUB_TOKEN is read from `gh auth token` for convenience.
#
# Prerequisites (one-time, all manual — no GitHub API for any of these):
#   1. Register the App at https://github.com/settings/apps/new
#   2. Generate a private key (.pem) on the App's settings page
#   3. Install the App in every repo listed under var.consumer_repositories
#   4. Persist the credentials into gopass under the canonical store path
#      `internet/github.com/nolte/apps/<app-slug>/`:
#        gopass insert    internet/github.com/nolte/apps/nolte-portfolio-app/appid
#        gopass insert    internet/github.com/nolte/apps/nolte-portfolio-app/slug
#        gopass insert -m internet/github.com/nolte/apps/nolte-portfolio-app/private_key < key.pem
#
# See docs/en/portfolio-app.md for the full operator runbook.
#
# Per-session prerequisites:
#   - gh CLI authenticated as the account that owns var.consumer_repositories
#   - gopass unlocked
#
# This file is meant to be *sourced*, so it deliberately does NOT `set -euo
# pipefail`: those options would persist in the caller's interactive shell and
# turn the next failing command into a shell exit. Every failure path below is
# handled explicitly with `return 1 2>/dev/null || exit 1` instead.

# gopass store path. Override via PORTFOLIO_APP_GOPASS_PATH if the App lives
# under a different prefix; the default matches the nolte-managed gopass tree.
GOPASS_PATH="${PORTFOLIO_APP_GOPASS_PATH:-internet/github.com/nolte/apps/nolte-portfolio-app}"

if ! command -v gopass >/dev/null 2>&1; then
  echo "error: gopass not in PATH" >&2
  return 1 2>/dev/null || exit 1
fi

if ! command -v gh >/dev/null 2>&1; then
  echo "error: gh CLI not in PATH" >&2
  return 1 2>/dev/null || exit 1
fi

if ! TF_VAR_app_id="$(gopass show -o "${GOPASS_PATH}/appid")" || [ -z "${TF_VAR_app_id}" ]; then
  echo "error: could not read ${GOPASS_PATH}/appid from gopass" >&2
  return 1 2>/dev/null || exit 1
fi
if ! TF_VAR_app_slug="$(gopass show -o "${GOPASS_PATH}/slug")" || [ -z "${TF_VAR_app_slug}" ]; then
  echo "error: could not read ${GOPASS_PATH}/slug from gopass" >&2
  return 1 2>/dev/null || exit 1
fi
# `-n` (no-parsing) preserves the full multi-line PEM body; `-o` (oneline)
# would silently truncate the key to its `-----BEGIN ...-----` header line.
if ! TF_VAR_app_private_key="$(gopass show -n "${GOPASS_PATH}/private_key")" || [ -z "${TF_VAR_app_private_key}" ]; then
  echo "error: could not read ${GOPASS_PATH}/private_key from gopass" >&2
  return 1 2>/dev/null || exit 1
fi
# Same App ID under the variable name the terraform/repos root module uses
# for ruleset bypass actors (var.portfolio_app_id).
TF_VAR_portfolio_app_id="${TF_VAR_app_id}"
if ! GITHUB_TOKEN="$(gh auth token)" || [ -z "${GITHUB_TOKEN}" ]; then
  echo "error: gh auth token failed; run 'gh auth login' first" >&2
  return 1 2>/dev/null || exit 1
fi

export TF_VAR_app_id TF_VAR_app_slug TF_VAR_app_private_key TF_VAR_portfolio_app_id GITHUB_TOKEN

echo "portfolio-app env loaded:"
echo "  TF_VAR_app_id           = (${#TF_VAR_app_id} chars)"
echo "  TF_VAR_app_slug         = ${TF_VAR_app_slug}"
echo "  TF_VAR_app_private_key  = (${#TF_VAR_app_private_key} chars, sensitive)"
echo "  TF_VAR_portfolio_app_id = (${#TF_VAR_portfolio_app_id} chars)"
echo "  GITHUB_TOKEN            = (${#GITHUB_TOKEN} chars, sensitive)"
