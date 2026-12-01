#!/bin/sh
# review: Monthly Money Review (Phase 7).
# Called by n8n: POST http://claude-runner:9000/hooks/review  with JSON body {"totals": "<text>"}
# n8n adds everything up first and sends ONLY category totals. Claude never sees single ledger entries,
# and the ledger file itself is hidden from this container (20-Areas/Private is an empty folder here).
# Always prints ONE JSON object (even on failure).

PROMPTS=/vault/_System/agents
TIME_LIMIT=120                  # seconds; no tools, so this is one short answer

fail() {
  printf '{"is_error":true,"subtype":"runner_error","result":"%s"}\n' "$1"
  exit 0
}

# 1. The totals text, capped at 4000 characters, passed as ONE argument.
totals=$(printf '%s' "$1" | tr -d '\r' | head -c 4000)
[ -z "$(printf '%s' "$totals" | tr -d ' \n')" ] && fail "no totals sent"

# 2. Guardrail: daily cap (normally this runs once a month).
. /opt/runner/guard.sh
daily_cap review "${REVIEW_DAILY_CAP:-3}"

# 3. Prompt file.
[ -r "$PROMPTS/money-review.md" ] || fail "prompt file missing"
PROMPT=$(cat "$PROMPTS/money-review.md")

# 4. Output shape.
SCHEMA='{"type":"object","properties":{"headline":{"type":"string"},"review":{"type":"string"},"observations":{"type":"array","items":{"type":"string"}},"ideas":{"type":"array","items":{"type":"string"}}},"required":["headline","review","observations","ideas"]}'

# 5. Run Claude: Sonnet, NO tools at all (it only reads the totals we pass in).
cd /tmp || fail "no tmp folder"
out=$(timeout "$TIME_LIMIT" claude -p "$totals" \
  --model sonnet \
  --append-system-prompt "$PROMPT" \
  --tools "" \
  --permission-mode dontAsk \
  --max-turns 4 \
  --json-schema "$SCHEMA" \
  --output-format json \
  --no-session-persistence 2>/dev/null)
status=$?

[ "$status" -eq 124 ] && fail "timed out after 2 min"
[ -z "$out" ] && fail "claude exited with code $status and no output"
printf '%s\n' "$out"
