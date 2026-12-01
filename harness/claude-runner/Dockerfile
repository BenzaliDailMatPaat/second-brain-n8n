# brain-claude-runner: Claude Code (claude -p) behind a tiny HTTP trigger, for n8n to call.
# Why a separate container: Claude only sees the vault read-only, never n8n's credentials.

FROM alpine:3.22

# Runtime deps Claude Code needs on Alpine (musl): libgcc, libstdc++, ripgrep.
# webhook = adnanh/webhook, turns an HTTP request into running a script (no custom server code).
# tini = clean process handling inside the container.
# tzdata = timezone files, so TZ=Asia/Manila really gives Manila time (without it Alpine silently uses UTC).
RUN apk add --no-cache bash curl libgcc libstdc++ ripgrep webhook tini tzdata \
 && wget -O /etc/apk/keys/claude-code.rsa.pub https://downloads.claude.ai/keys/claude-code.rsa.pub \
 && echo "https://downloads.claude.ai/claude-code/apk/stable" >> /etc/apk/repositories \
 && apk add --no-cache claude-code \
 && adduser -D -h /home/claude claude

# Claude's own settings inside the container (no shell, no edits, hide harness secrets)
COPY --chown=claude:claude settings.json /home/claude/.claude/settings.json

# Folder for the daily-cap counters (guard.sh). The claude_usage volume is mounted here;
# creating it in the image first makes Docker give the new volume claude's ownership.
RUN mkdir -p /home/claude/usage && chown claude:claude /home/claude/usage

# HTTP routes and the scripts they run. sed strips Windows line endings just in case.
COPY hooks.yaml /etc/webhook/hooks.yaml
COPY scripts/ /opt/runner/
RUN sed -i 's/\r$//' /opt/runner/*.sh /etc/webhook/hooks.yaml && chmod +x /opt/runner/*.sh

USER claude
WORKDIR /home/claude

# Listens on port 9000 inside the Docker network only (no port published to Windows).
ENTRYPOINT ["/sbin/tini", "--"]
CMD ["webhook", "-hooks", "/etc/webhook/hooks.yaml", "-port", "9000", "-verbose"]
