#!/bin/sh
# guard.sh: shared guardrails for the Claude hooks (Phase 6 Step 6).
# Not a hook itself. ask.sh and deep.sh load it with ". /opt/runner/guard.sh"
# and must define fail() first (fail prints the error JSON and exits).
#
# Caps come from docker-compose.yml (DEEP_DAILY_CAP, ASK_DAILY_CAP).
# Change them there and run "docker compose up -d claude-runner", no rebuild needed.
# The defaults below are only used if compose doesn't set them.

USAGE_DIR=/home/claude/usage    # Docker volume "claude_usage", so counts survive rebuilds
DEEP_DAILY_CAP=${DEEP_DAILY_CAP:-8}
ASK_DAILY_CAP=${ASK_DAILY_CAP:-40}

mkdir -p "$USAGE_DIR" 2>/dev/null || fail "usage folder not writable"

# one_at_a_time <name>: refuse to start if another <name> job is still running.
# flock holds a lock on a file for as long as this script runs (fd 9 stays open),
# and the lock is released automatically when the script ends, even on a crash or timeout.
one_at_a_time() {
  exec 9>"$USAGE_DIR/$1.lock"
  flock -n 9 || fail "another $1 job is still running, try again in a few minutes"
}

# daily_cap <name> <cap>: stop if today's cap is reached, otherwise count this run.
# Counts STARTED runs (one line each in usage/YYYY-MM-DD-<name>.count), so failed runs count too.
# A short lock (fd 8) makes check + count one step, so two messages at once can't both slip past.
daily_cap() {
  count_file="$USAGE_DIR/$(date +%F)-$1.count"
  exec 8>"$USAGE_DIR/count.lock"
  flock 8
  if [ -f "$count_file" ]; then used=$(wc -l < "$count_file"); else used=0; fi
  used=$((used + 0))   # BusyBox wc may pad with spaces; this makes it a clean number
  [ "$used" -ge "$2" ] && fail "daily cap reached ($used/$2 $1 runs today, resets at midnight)"
  date '+%H:%M:%S' >> "$count_file"
  exec 8>&-            # release the short lock
}
