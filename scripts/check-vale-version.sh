#!/usr/bin/env bash
# Refuse a Vale pin that disagrees with itself or with .tool-versions.
#
# .vale-version is what CI installs Vale from (nolte/gh-plumbing/actions/setup-vale);
# .tool-versions pins the local, asdf-managed binary. A drift between them makes
# local and CI runs report different alerts without failing anywhere, and a
# VALE_SHA256 line for another version is the shape a version-only bump leaves.
# Modelled on gh-plumbing's scripts/vale_version.py. Reads only.
#
# Usage: scripts/check-vale-version.sh [repository-root]
set -euo pipefail

root="${1:-.}"
pin="$root/.vale-version"
tools="$root/.tool-versions"
rc=0

fail() {
  echo "check-vale-version: $*" >&2
  rc=1
}

if [ ! -f "$pin" ]; then
  echo "check-vale-version: $pin is missing; CI can't install Vale without it" >&2
  exit 1
fi

version_re='^VALE_VERSION=([0-9]+\.[0-9]+\.[0-9]+)$'
sha_re='^VALE_SHA256=[0-9a-f]{64}  vale_([0-9]+\.[0-9]+\.[0-9]+)_Linux_64-bit\.tar\.gz$'

versions=()
sha_versions=()
while IFS= read -r line || [ -n "$line" ]; do
  case "$line" in '' | '#'*) continue ;; esac
  if [[ $line =~ $version_re ]]; then
    versions+=("${BASH_REMATCH[1]}")
  elif [[ $line =~ $sha_re ]]; then
    sha_versions+=("${BASH_REMATCH[1]}")
  else
    fail ".vale-version: unexpected or malformed line: $line"
  fi
done <"$pin"

[ "${#versions[@]}" -eq 1 ] || fail ".vale-version needs exactly one VALE_VERSION line, found ${#versions[@]}"
[ "${#sha_versions[@]}" -eq 1 ] || fail ".vale-version needs exactly one VALE_SHA256 line, found ${#sha_versions[@]}"
[ "$rc" -eq 0 ] || exit "$rc"

version="${versions[0]}"
if [ "${sha_versions[0]}" != "$version" ]; then
  fail ".vale-version: VALE_SHA256 is the checksum of vale ${sha_versions[0]}, but VALE_VERSION is $version." \
    "Replace it with the Linux_64-bit line of vale_${version}_checksums.txt from the v$version release."
fi

tool_version="$(awk '$1 == "vale" {print $2}' "$tools" 2>/dev/null || true)"
if [ -z "$tool_version" ]; then
  fail ".tool-versions has no vale line to compare with .vale-version ($version)"
elif [ "$tool_version" != "$version" ]; then
  fail ".tool-versions pins vale $tool_version, .vale-version pins $version. Make them agree, so local runs and CI report the same alerts."
fi

exit "$rc"
