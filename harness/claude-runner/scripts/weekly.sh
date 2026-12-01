#!/bin/sh
# weekly: Weekly Review (Phase 7).
# Called by n8n: POST http://claude-runner:9000/hooks/weekly  with JSON body {"week": "YYYY-MM-DD to YYYY-MM-DD"}
# Claude reads projects, this week's daily plans and the agent logs (read-only), then writes a short review.
# Always prints ONE JSON object (even on failure).

PROMPTS=/vault/_System/agents
MAX_TURNS=25                    # it opens several notes (projects + up to 7 daily plans)
TIME_LIMIT=300                  # seconds (5 min hard kill)

fail() {
  printf '{"is_error":true,"subtype":"runner_error","result":"%s"}\n' "$1"
  exit 0
}

# 1. The week range. Only digits, dashes, spaces and lowercase letters are kept, max 40 characters.
week=$(printf '%s' "$1" | tr -cd '0-9a-z -' | cut -c1-40)
[ -z "$(printf '%s' "$week" | tr -d ' ')" ] && fail "no week sent"

# 2. Guardrail: daily cap.
. /opt/runner/guard.sh
daily_cap weekly "${WEEKLY_DAILY_CAP:-3}"

# 3. Prompt file + today's date.
[ -r "$PROMPTS/weekly-review.md" ] || fail "prompt file missing"
PROMPT=$(cat "$PROMPTS/weekly-review.md")
TODAY=$(date '+%Y-%m-%d, %A')

# 4. Output shape.
SCHEMA='{"type":"object","properties":{"headline":{"type":"string"},"wins":{"type":"array","items":{"type":"string"}},"slipped":{"type":"array","items":{"type":"string"}},"deadlines":{"type":"array","items":{"type":"string"}},"next_week":{"type":"array","items":{"type":"string"}},"note":{"type":"string"}},"required":["headline","wins","slipped","deadlines","next_week","note"]}'

# 5. Run Claude inside the vault: Sonnet, read-only file tools only.
cd /vault || fail "vault not mounted"
out=$(timeout "$TIME_LIMIT" claude -p "TODAY: $TODAY
WEEK: $week" \
  --model sonnet \
  --append-system-prompt "$PROMPT" \
  --tools "Read,Grep,Glob" \
  --allowedTools "Read,Grep,Glob" \
  --permission-mode dontAsk \
  --max-turns "$MAX_TURNS" \
  --json-schema "$SCHEMA" \
  --output-format json \
  --no-session-persistence 2>/dev/null)
status=$?

[ "$status" -eq 124 ] && fail "timed out after 5 min"
[ -z "$out" ] && fail "claude exited with code $status and no output"
printf '%s\n' "$out"
