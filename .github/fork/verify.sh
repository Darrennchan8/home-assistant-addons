#!/usr/bin/env bash
# Fail if the overlaid add-on is missing anything this fork relies on.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
cfg=$here/../../claude-terminal/config.yaml

[ "$(yq '.slug' "$cfg")" = claude_code ] || { echo "slug not overridden"; exit 1; }
for t in $(yq '.[].type' "$here/map.yaml"); do
    yq -e ".map[] | select(.type == \"$t\" and .read_only == false)" "$cfg" > /dev/null \
        || { echo "missing read-write mapping: $t"; exit 1; }
done
# Exactly one mount at /config: the deprecated config type would collide
[ "$(yq '[.map[] | select(.type == "config" or .path == "/config")] | length' "$cfg")" = 1 ] \
    || { echo "more than one mapping at /config"; exit 1; }
# backup_exclude patterns are anchored on the data folder, named after the slug
[ "$(yq '[.backup_exclude[]? | select(test("claude_terminal"))] | length' "$cfg")" = 0 ] \
    || { echo "backup_exclude still anchored on the old slug"; exit 1; }
# The fork's own image, at upstream's version plus the fork revision
[ "$(yq '.image' "$cfg")" = "ghcr.io/darrennchan8/{arch}-addon-claude-code" ] \
    || { echo "image not pointed at the fork's GHCR"; exit 1; }
rev=$(tr -d '[:space:]' < "$here/image/REVISION")
grep -Eq "^[0-9]+\.[0-9]+\.[0-9]+\.${rev}\$" <<< "$(yq '.version' "$cfg")" \
    || { echo "version $(yq '.version' "$cfg") is not <upstream x.y.z>.${rev}"; exit 1; }
[ "$(yq '.schema.enable_codex_remote_control' "$cfg")" = "bool?" ] \
    || { echo "enable_codex_remote_control missing from schema"; exit 1; }
for p in home/.codex/packages home/.codex/sessions 'home/.codex/thread_history_*'; do
    P="*_claude_code/$p" yq -e '.backup_exclude[] | select(. == strenv(P))' "$cfg" > /dev/null \
        || { echo "$p not excluded from backups"; exit 1; }
done
[ "$(grep -c '<!-- fork:codex' "$here/../../claude-terminal/DOCS.md")" = 1 ] \
    || { echo "Codex section missing from DOCS.md, or added twice"; exit 1; }
echo "overlay OK"
