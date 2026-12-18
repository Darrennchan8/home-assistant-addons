#!/usr/bin/env bash
# Rebuild the working tree as upstream's files at <commit> (everything
# outside .github/) plus this fork's overlay, and verify it. Run from the
# repo root; leaves the result unstaged-but-added for the caller to inspect
# or commit. The same commit always yields the same tree, so the workflow's
# jobs can each rebuild it instead of passing it between them.
set -euo pipefail

sha=${1:?usage: sync.sh <upstream-commit>}
git fetch -q --no-tags https://github.com/heytcass/home-assistant-addons.git "$sha"
git ls-files -z -- . ':!:.github' | xargs -0 -r git rm -q --
git checkout "$sha" -- . ':!:.github'
.github/fork/apply.sh
.github/fork/verify.sh
git add -A
