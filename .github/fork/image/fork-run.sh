#!/usr/bin/with-contenv bashio
# Fork entrypoint: start this fork's extras in the background, then hand
# the container over to upstream's /run.sh, unchanged. Nothing here may
# block or fail startup.

codex_rc=$(bashio::config 'enable_codex_remote_control' 'false' 2>/dev/null) || codex_rc=false
if [ "$codex_rc" = "true" ]; then
    /opt/fork/codex-remote-control.sh &
fi

exec /run.sh "$@"
