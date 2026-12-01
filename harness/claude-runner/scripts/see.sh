#!/bin/sh
# see: describe a picture sent on Telegram (Phase 7).
# Called by n8n: POST http://claude-runner:9000/hooks/see
#   with JSON body {"path": "30-Resources/Attachments/<file>", "caption": "<text>"}
# n8n saves the picture into the vault first; Claude opens that one file (read-only) and describes it.
# Pictures sent with a "private:" caption never come here (n8n keeps them in 20-Areas/Private).
# Always prints ONE JSON object (even on failure).

PROMPTS=/vault/_System/agents
TIME_LIMIT=120                  # seconds

fail() {
  printf '{"is_error":true,"subtype":"runner_error","result":"%s"}\n' "$1"
  exit 0
}

# 1. The picture must be a plain file name inside 30-Resources/Attachments
#    (letters, digits, dot, dash, underscore). Anything else is refused,
#    so this hook can't be pointed at other files.
p=$(printf '%s' "$1" | tr -d '\r\n')
name=${p#30-Resources/Attachments/}
[ "$p" = "30-Resources/Attachments/$name" ] || fail "picture path not allowed"
[ -z "$name" ] && fail "empty picture name"
[ -n "$(printf '%s' "$name" | tr -d 'A-Za-z0-9._-')" ] && fail "picture name has unusual characters"
[ -r "/vault/$p" ] || fail "picture not found in the vault"

# 2. Caption: newlines become spaces, max 500 characters.
caption=$(printf '%s' "$2" | tr '\r\n' '  ' | cut -c1-500)
[ -z "$caption" ] && caption="(none)"

# 3. Guardrail: daily cap.
. /opt/runner/guard.sh
daily_cap see "${SEE_DAILY_CAP:-20}"

# 4. Prompt file.
[ -r "$PROMPTS/picture-notes.md" ] || fail "prompt file missing"
PROMPT=$(cat "$PROMPTS/picture-notes.md")

# 5. Output shape.
SCHEMA='{"type":"object","properties":{"title":{"type":"string"},"description":{"type":"string"},"text_in_picture":{"type":"string"},"kind":{"type":"string","enum":["photo","screenshot","document","receipt","diagram","whiteboard","other"]}},"required":["title","description","text_in_picture","kind"]}'

# 6. Run Claude: Haiku, Read tool only (to open the picture).
cd /vault || fail "vault not mounted"
out=$(timeout "$TIME_LIMIT" claude -p "PICTURE: /vault/$p
CAPTION: $caption" \
  --model haiku \
  --append-system-prompt "$PROMPT" \
  --tools "Read" \
  --allowedTools "Read" \
  --permission-mode dontAsk \
  --max-turns 5 \
  --json-schema "$SCHEMA" \
  --output-format json \
  --no-session-persistence 2>/dev/null)
status=$?

[ "$status" -eq 124 ] && fail "timed out after 2 min"
[ -z "$out" ] && fail "claude exited with code $status and no output"
printf '%s\n' "$out"
