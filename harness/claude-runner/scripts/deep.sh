#!/bin/sh
# deep: Deep Research (Phase 4B).
# Called by n8n: POST http://claude-runner:9000/hooks/deep  with JSON body {"query": "<topic>"}
# Always prints ONE JSON object (even on failure), so n8n can always report what happened.

PROMPTS=/vault/_System/agents   # read-only vault mount; edit prompts in Obsidian, no rebuild needed
MAX_TURNS=15                    # ~1 turn per search or page read
TIME_LIMIT=600                  # seconds (10 min hard kill)

# fail <reason>: print an error in the same JSON shape claude uses, then stop.
fail() {
  printf '{"is_error":true,"subtype":"runner_error","result":"%s"}\n' "$1"
  exit 0
}

# 1. Clean the topic: newlines become spaces, max 300 characters.
#    It is passed to claude as ONE argument (never pasted into a shell command), so it can't run anything.
q=$(printf '%s' "$1" | tr '\r\n' '  ' | cut -c1-300)
[ -z "$(printf '%s' "$q" | tr -d ' ')" ] && fail "empty query"

# 1b. Guardrails (guard.sh): one deep job at a time, then the daily cap.
. /opt/runner/guard.sh
one_at_a_time deep
daily_cap deep "$DEEP_DAILY_CAP"

# 2. Prompt = your research-agent.md + the deep-mode add-on (add-on wins on conflicts).
[ -r "$PROMPTS/research-agent.md" ] && [ -r "$PROMPTS/deep-research.md" ] || fail "prompt files missing"
PROMPT=$(cat "$PROMPTS/research-agent.md"; printf '\n\n'; cat "$PROMPTS/deep-research.md")

# 3. Output shape, so n8n gets clean fields (not free text with mangled URLs).
SCHEMA='{"type":"object","properties":{"summary":{"type":"string"},"key_points":{"type":"array","items":{"type":"string"}},"gaps":{"type":"array","items":{"type":"string"}},"sources":{"type":"array","items":{"type":"object","properties":{"n":{"type":"integer"},"title":{"type":"string"},"url":{"type":"string"}},"required":["n","title","url"]}}},"required":["summary","key_points","gaps","sources"]}'

# 4. Run Claude: Sonnet, web tools only, anything else is refused without asking.
out=$(timeout "$TIME_LIMIT" claude -p "QUESTION: $q" \
  --model sonnet \
  --append-system-prompt "$PROMPT" \
  --tools "WebSearch,WebFetch" \
  --allowedTools "WebSearch,WebFetch" \
  --permission-mode dontAsk \
  --max-turns "$MAX_TURNS" \
  --json-schema "$SCHEMA" \
  --output-format json \
  --no-session-persistence 2>/dev/null)
status=$?

# 5. Report. 124 = killed by timeout.
[ "$status" -eq 124 ] && fail "timed out after 10 min"
[ -z "$out" ] && fail "claude exited with code $status and no output"
printf '%s\n' "$out"
