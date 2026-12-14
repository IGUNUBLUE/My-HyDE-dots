#!/usr/bin/env bash
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"
case $(uname -sm) in
    'Linux x86_64')
        asset=378332058
        sha=551f6fc83ea457d62a0d98237cbad105af8d557003051f41f3e7ca7b3f2470eb ;;
    'Linux aarch64')
        asset=378332057
        sha=e4a487ee7ccd7d3a7f7ec08657610aa3606637dab924210b3aee62570fb4b080 ;;
    *) echo 'Gitleaks setup supports Linux x86_64 and aarch64.' >&2; exit 1 ;;
esac

hooks=$(git config --get core.hooksPath || true)
if [[ $hooks != .githooks && ( -n $hooks || -e $(git rev-parse --git-path hooks/pre-commit) ) ]]; then
    echo 'Existing hooks detected. Review them before configuring .githooks.' >&2
    exit 1
fi
bin=$(git rev-parse --git-common-dir)/privacy
mkdir -p "$bin"
tmp=$(mktemp -d "$bin/setup.XXXXXXXX")
trap 'rm -rf -- "$tmp"' EXIT
# Gitleaks v8.30.1 release assets. Verify the archive before extraction.
curl -fsSL --retry 3 --proto '=https' -H 'Accept: application/octet-stream' \
    "https://api.github.com/repos/gitleaks/gitleaks/releases/assets/$asset" -o "$tmp/archive"
printf '%s  %s\n' "$sha" "$tmp/archive" | sha256sum --check --status
tar -xzf "$tmp/archive" -C "$tmp" gitleaks
"$tmp/gitleaks" version
mv "$tmp/gitleaks" "$bin/gitleaks"
git config --local core.hooksPath .githooks
