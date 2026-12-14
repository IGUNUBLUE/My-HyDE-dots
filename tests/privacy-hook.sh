#!/usr/bin/env bash
# Exercise real commits in a disposable clone with no remote.
set -euo pipefail
root=$(git rev-parse --show-toplevel)
scanner=$(git rev-parse --path-format=absolute --git-common-dir)/privacy/gitleaks
test -x "$scanner"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
git init -q "$tmp"
cd "$tmp"
git config user.name Test
git config user.email test@example.org
git config commit.gpgsign false
git config core.hooksPath .githooks
mkdir tools .git/privacy
cp -r "$root/.githooks" .
cp "$root/tools/privacy.py" tools/
ln -s "$scanner" .git/privacy/gitleaks

reject() {
    printf '%s\n' "$1" > example
    git add example
    printf 'safe\n' > example
    if git commit -qm rejected > result 2>&1; then
        echo 'Unexpected commit' >&2
        exit 1
    fi
    grep -qiF "$2" result
    if grep -qF "$1" result; then
        echo 'Unredacted match in hook output' >&2
        exit 1
    fi
}

reject "/home/""synthetic" 'literal home'
reject "gho_$(printf '%s' {a..z} {0..9})" 'credential'
sample=$(printf synthetic | sha256sum | cut -c1-36)
reject "client_secret = \"$sample\"" 'leaks found'
if grep -qF "$sample" result; then exit 1; fi
git add example
printf '/home/%s\n' synthetic > example
git commit -qm accepted
test "$(git show HEAD:example)" = safe
echo 'Privacy hook passed.'
