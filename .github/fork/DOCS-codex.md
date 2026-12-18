<!-- fork:codex (appended by .github/fork/apply.sh) -->

## OpenAI Codex (this fork)

This fork's image also includes the [OpenAI Codex](https://developers.openai.com/codex) CLI. Run `codex` in the terminal to use it there. It can also run headless with **remote control**, so you can drive it from the ChatGPT / Codex apps:

| Option | Default | Description |
|--------|---------|-------------|
| `enable_codex_remote_control` | `false` | Keep a `codex remote-control` daemon running, so this add-on shows up as a machine in the ChatGPT / Codex apps. It appears under the container's hostname (something like `xxxxxxxx-claude-code`); Codex has no setting for another name. The daemon is checked every 5 minutes and restarted if it has died. |

Setup:

1. Run `codex login --device-auth` in the terminal once and follow the link. The login is stored in `/data/home/.codex` and survives restarts and updates.
2. Turn on `enable_codex_remote_control` and restart the add-on. Within a minute the add-on log shows `Codex remote control connected`.

The daemon installs its own self-updating copy of Codex into `/data/home/.codex/packages` (about 400 MB). That copy is left out of backups; after a restore it is rebuilt from the bundled CLI. Your Codex sessions in `/data/home/.codex/sessions` *are* backed up, so expect them to add to backup size over time.

**Security**: anyone signed in to your ChatGPT account can start Codex threads here. These run as root with the same access as Claude: read/write access to `/config` and the other mounted folders, and the Supervisor API.
