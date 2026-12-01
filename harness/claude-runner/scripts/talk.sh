#!/bin/sh
# talk: AI Village v3, the user talks to a villager (one of their n8n agents).
# Called by n8n 21 Village Talk: POST http://claude-runner:9000/hooks/talk
#   with JSON body {"who": "...", "facts": "...", "files": "...", "history": "...", "message": "..."}
# Always prints ONE JSON object (even on failure), so n8n can fall back to qwen3.

PROMPTS=/vault/_System/agents   # read-only vault mount
MAX_TURNS=6                     # a few reads of the spec / workflow JSON
TIME_LIMIT=120                  # seconds; the user is waiting in the game

fail() {
  printf '{"is_error":true,"subtype":"runner_error","result":"%s"}\n' "$1"
  exit 0
}

# 1. Clean the inputs: passed to claude as ONE argument each, never through a shell.
who=$(printf '%s' "$1" | tr '\r\n' '  ' | cut -c1-120)
facts=$(printf '%s' "$2" | tr -d '\r' | head -c 2500)
files=$(printf '%s' "$3" | tr '\r\n' '  ' | cut -c1-300)
history=$(printf '%s' "$4" | tr -d '\r' | head -c 2000)
msg=$(printf '%s' "$5" | tr '\r\n' '  ' | cut -c1-400)
[ -z "$(printf '%s' "$msg" | tr -d ' ')" ] && fail "empty message"
[ -z "$history" ] && history="(none)"

# 2. Own daily cap, so village chat never eats the ask: budget.
. /opt/runner/guard.sh
daily_cap talk "${TALK_DAILY_CAP:-30}"
MODEL=${TALK_MODEL:-haiku}

# 3. Prompt = the "## Prompt" part of village-talk.md.
[ -r "$PROMPTS/village-talk.md" ] || fail "prompt file missing"
PROMPT=$(sed -n '/^## Prompt/,$p' "$PROMPTS/village-talk.md")

SCHEMA='{"type":"object","properties":{"reply":{"type":"string"},"fix_steps":{"type":"array","items":{"type":"string"}}},"required":["reply","fix_steps"]}'

cd /vault || fail "vault not mounted"
out=$(timeout "$TIME_LIMIT" claude -p "WHO: $who
FACTS:
$facts
FILES: $files
HISTORY:
$history
MESSAGE: $msg" \
  --model "$MODEL" \
  --append-system-prompt "$PROMPT" \
  --tools "Read,Grep,Glob" \
  --allowedTools "Read,Grep,Glob" \
  --permission-mode dontAsk \
  --max-turns "$MAX_TURNS" \
  --json-schema "$SCHEMA" \
  --output-format json \
  --no-session-persistence 2>/dev/null)
status=$?

[ "$status" -eq 124 ] && fail "timed out after 2 min"
[ -z "$out" ] && fail "claude exited with code $status and no output"
printf '%s\n' "$out"
