# Fork-only image: upstream's published add-on image for the same version,
# plus OpenAI Codex. Nothing of upstream's is patched; /fork-run.sh starts
# the Codex side and then execs upstream's /run.sh unchanged.
ARG BUILD_FROM
FROM ${BUILD_FROM}

ARG BUILD_ARCH
ARG BUILD_VERSION

SHELL ["/bin/ash", "-o", "pipefail", "-c"]

# Codex CLI, latest release at build time, as the official self-contained
# musl package (CLI plus its bundled rg and bwrap). Baked in like upstream's
# Claude Code so `codex login` works with no network on the boot path. The
# remote-control daemon copies it into ~/.codex/packages on first start and
# keeps that copy updated itself, so this one is only a bootstrap. Built on
# native runners for both arches, so the --version check runs for real.
RUN case "$(apk --print-arch)" in \
        x86_64)  codex_target="x86_64-unknown-linux-musl" ;; \
        aarch64) codex_target="aarch64-unknown-linux-musl" ;; \
        *) echo "Unsupported architecture: $(apk --print-arch)" >&2; exit 1 ;; \
    esac \
    && mkdir -p /opt/codex \
    && curl -fsSL "https://github.com/openai/codex/releases/latest/download/codex-package-${codex_target}.tar.gz" \
        | tar -xz -C /opt/codex \
    && ln -s /opt/codex/bin/codex /usr/local/bin/codex \
    && /opt/codex/bin/codex --version

COPY fork-run.sh /fork-run.sh
COPY codex-remote-control.sh /opt/fork/codex-remote-control.sh
RUN chmod +x /fork-run.sh /opt/fork/codex-remote-control.sh

LABEL \
    io.hass.type="addon" \
    io.hass.arch="${BUILD_ARCH}" \
    io.hass.version="${BUILD_VERSION}" \
    org.opencontainers.image.title="Home Assistant Add-on: Claude Code (with Codex)" \
    org.opencontainers.image.source="https://github.com/Darrennchan8/home-assistant-addons" \
    org.opencontainers.image.licenses="MIT"

CMD ["/fork-run.sh"]
