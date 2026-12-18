#!/usr/bin/with-contenv bashio
# Fork-only: keep `codex remote-control` running so Codex in this add-on can
# be driven from the ChatGPT / Codex apps. Started in the background by
# /fork-run.sh when enable_codex_remote_control is on.
#
# `codex remote-control start` is idempotent (about half a second when the
# daemon is already up), so calling it on a timer is the whole supervisor:
# it brings the daemon back if it dies. On first start it installs a
# self-updating copy of Codex into ~/.codex/packages (left out of backups;
# rebuilt from the bundled CLI without network). A start that fails leaves a
# daemon behind that never recovers, so failures stop it before the next try.
# Until Codex is logged in there is nothing to start: only the (cheap) login
# check runs, so remote control comes up within a minute of logging in.

# The persistent environment run.sh sets up for claude: Codex keeps its
# login and state in $HOME/.codex, which must be in /data
export HOME=/data/home
export XDG_CONFIG_HOME=/data/.config
export XDG_CACHE_HOME=/data/.cache
export XDG_STATE_HOME=/data/.local/state
export XDG_DATA_HOME=/data/.local/share
export PATH="$HOME/.local/bin:$PATH"

# Codex lists the add-on under the container hostname; there is no setting
# for a friendlier name
name=$(hostname)
state=""

while true; do
    if ! codex login status >/dev/null 2>&1; then
        [ "$state" = logged_out ] \
            || bashio::log.warning "Codex remote control is waiting for a login: run 'codex login --device-auth' in the terminal"
        state=logged_out
        sleep 60
        continue
    fi

    out=$(cd /config 2>/dev/null; codex remote-control start --json 2>&1) && rc=0 || rc=$?
    status=$(tail -n 1 <<<"$out" | jq -r '.status? // empty' 2>/dev/null) || status=""

    if [ "$rc" -eq 0 ] && [ "$status" = connected ]; then
        [ "$state" = connected ] \
            || bashio::log.info "Codex remote control connected: '${name}' is available in the ChatGPT / Codex apps"
        state=connected
        sleep 300
    else
        [ "$state" = failed ] \
            || bashio::log.warning "Codex remote control could not connect, retrying every minute: $(tail -n 1 <<<"$out")"
        state=failed
        codex remote-control stop >/dev/null 2>&1 || true
        sleep 60
    fi
done
