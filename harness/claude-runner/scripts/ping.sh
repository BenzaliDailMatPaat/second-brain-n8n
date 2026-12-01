#!/bin/sh
# ping: proves the runner is logged in (subscription token) and can answer.
# --disallowedTools "*" removes every tool, so this can only talk, not touch anything.
# timeout 120 kills it if it hangs. JSON output so n8n can read the result field.
exec timeout 120 claude -p "Reply with exactly: runner OK" \
  --output-format json \
  --max-turns 1 \
  --disallowedTools "*" \
  --no-session-persistence
