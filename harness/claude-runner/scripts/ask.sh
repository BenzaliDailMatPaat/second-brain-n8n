#!/bin/sh
# ask: Ask My Notes (Phase 6 Step 5, upgraded in Phase 7).
# Called by n8n: POST http://claude-runner:9000/hooks/ask
#   with JSON body {"query": "<question>", "hints": "<notes found by meaning-search>"}
# Always prints ONE JSON object (even on failure), so n8n can always report what happened.

PROMPTS=/vault/_System/agents   # read-only vault mount; edit the prompt in Obsidian, no rebuild needed
MAX_TURNS=12                    # ~1 turn per search or note read
TIME_LIMIT=240                  # seconds (4 min hard kill); note questions should be quick

# fail <reason>: print an error in the same JSON shape claude uses, then stop.
fail() {
  printf '{"is_error":true,"subtype":"runner_error","result":"%s"}\n' "$1"
  exit 0
}

# 1. Clean the question: newlines become spaces, max 500 characters.
#    It is passed to claude as ONE argument (never pasted into a shell command), so it can't run anything.
q=$(printf '%s' "$1" | tr '\r\n' '  ' | cut -c1-500)
[ -z "$(printf '%s' "$q" | tr -d ' ')" ] && fail "empty question"

# 1a. Hints (Phase 7): note names + short snippets that n8n's local meaning-search found (public notes only).
#     Optional, capped at 4000 characters. Also passed as an argument, never run.
hints=$(printf '%s' "$2" | tr -d '\r' | head -c 4000)
[ -z "$hints" ] && hints="(none)"

# 1b. Guardrails (guard.sh): daily cap only. Asks are quick and light, so they may run next to a deep job.
. /opt/runner/guard.sh
daily_cap ask "$ASK_DAILY_CAP"

# 1c. Model (Phase 7): haiku by default, to go easy on the Pro limits. Change ASK_MODEL in docker-compose.yml.
MODEL=${ASK_MODEL:-haiku}

# 2. Prompt file + today's date (Manila time, needs tzdata in the image).
[ -r "$PROMPTS/ask-notes.md" ] || fail "prompt file missing"
PROMPT=$(cat "$PROMPTS/ask-notes.md")
TODAY=$(date '+%Y-%m-%d, %A')

# 3. Output shape, so n8n gets clean fields.
SCHEMA='{"type":"object","properties":{"answer":{"type":"string"},"found":{"type":"boolean"},"notes":{"type":"array","items":{"type":"object","properties":{"path":{"type":"string"},"why":{"type":"string"}},"required":["path","why"]}}},"required":["answer","found","notes"]}'

# 4. Run Claude inside the vault (so searches start there): read-only file tools only.
cd /vault || fail "vault not mounted"
out=$(timeout "$TIME_LIMIT" claude -p "TODAY: $TODAY
QUESTION: $q
CANDIDATE NOTES (from meaning-search, may be irrelevant):
$hints" \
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

# 5. Report. 124 = killed by timeout.
[ "$status" -eq 124 ] && fail "timed out after 4 min"
[ -z "$out" ] && fail "claude exited with code $status and no output"
printf '%s\n' "$out"
