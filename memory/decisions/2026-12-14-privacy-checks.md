# Publication checks

- Status: active
- Scope: Git hooks, validation, CI

## Context

Desktop snapshots can include user paths, network profiles or credentials.
This repository is public. A workflow runs only after data reaches GitHub.

## Evidence

Gitleaks 8.30.1 skipped an alphabetically ordered synthetic OAuth token.
The local prefix rule detected it. A generated client secret exercised
Gitleaks independently of the prefix rule.

## Decision

Check the Git index before committing, including when a working copy has
already been cleaned. Keep diagnostics free of matching lines. Keep the
verified scanner inside Git metadata, outside the desktop manifest.

## Validation

Run `./tools/setup-privacy.sh` and `./tests/privacy-hook.sh` in a development
clone. Run `./check.sh` for the privacy rules and the overlay suites.

## Exit criteria

Replace the hook when another pre-publication check covers staged content,
partial staging, redaction and the synthetic cases in the hook test.
