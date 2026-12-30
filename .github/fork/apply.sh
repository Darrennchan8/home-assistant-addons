#!/usr/bin/env bash
# Apply this fork's changes on top of a checkout of upstream. Idempotent:
# running it on an already-overlaid tree changes nothing.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../.." && pwd)
cfg=$root/claude-terminal/config.yaml
docs=$root/claude-terminal/DOCS.md

cp "$here/repository.yaml" "$root/repository.yaml"

yq -i '.name = "Claude Code" | .slug = "claude_code" | .panel_title = "Claude Code"' "$cfg"
yq -i '.description = "Web terminal with Anthropic'"'"'s Claude Code CLI and OpenAI Codex, with persistent auth"' "$cfg"

# The fork builds its own image (.github/fork/image: upstream's image for the
# same version plus Codex). Its version is upstream's with the fork revision
# appended as a fourth component, 2.7.0 -> 2.7.0.1: Supervisor compares
# versions with AwesomeVersion, which orders 2.7.0 < 2.7.0.1 < 2.7.0.2 <
# 2.7.1, so both an upstream release and a fork revision bump show up as an
# update (a "-suffix" would sort *below* 2.7.0 and never be offered).
# Strip an existing fork component first, so re-running is a no-op.
rev=$(tr -d '[:space:]' < "$here/image/REVISION")
REV=$rev yq -i '.version = (.version | sub("^([0-9]+[.][0-9]+[.][0-9]+)([.][0-9]+)?$"; "${1}")) + "." + strenv(REV)' "$cfg"
yq -i '.image = "ghcr.io/darrennchan8/{arch}-addon-claude-code"' "$cfg"

yq -i '.options.enable_codex_remote_control = false | .schema.enable_codex_remote_control = "bool?"' "$cfg"

# Upstream anchors its backup_exclude patterns on the add-on's data folder,
# whose name ends in the slug, so they have to follow the rename or they match
# nothing and every backup carries the caches.
yq -i 'with(select(.backup_exclude != null); .backup_exclude |= map(sub("^\\*_claude_terminal/"; "*_claude_code/")))' "$cfg"
# Codex data that doesn't belong in backups: the remote-control daemon's
# self-updating install (~400 MB, rebuilt from the bundled CLI on the next
# start), session history (grows without limit; the owner doesn't need it
# after a restore), and a Codex installed with npm into ~/.local together with
# its launcher (the image bundles one). Also uv's Python builds, which uv
# downloads again when needed.
for p in home/.codex/packages home/.codex/sessions 'home/.codex/thread_history_*' \
         home/.local/lib/node_modules/@openai home/.local/bin/codex .local/share/uv/python; do
    P="*_claude_code/$p" yq -i 'with(select((.backup_exclude // []) | contains([strenv(P)]) | not);
      .backup_exclude += [strenv(P)])' "$cfg"
done

# Normalise upstream's map (short "share:rw" strings, or the deprecated
# "config" type, which is homeassistant_config at /config), then put ours
# first so unique_by keeps our entry for every type we define.
MAP_FILE=$here/map.yaml yq -i '
  .map |= (
    map(
      (select(tag == "!!str") |= {"type": split(":")[0], "read_only": (split(":")[1] != "rw")})
      | (select(.type == "config") |= (.type = "homeassistant_config" | .path = "/config"))
    )
    | (load(strenv(MAP_FILE)) + .) | unique_by(.type)
  )' "$cfg"

if ! grep -q '<!-- fork:codex' "$docs"; then
    printf '\n' >> "$docs"
    cat "$here/DOCS-codex.md" >> "$docs"
fi
