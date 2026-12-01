# Agent Status (20)
Purpose: answer "status" on Telegram with when each agent last ran, so the owner can see at a glance if something stopped.
Trigger: Telegram bare word `status` (via 03 Classify) + Manual Test.
Brain: code only (dates and counting, no model needed).
Output: Telegram reply.
Reads: last "- " line of each `_System/logs/*-log.md` (only the date and time, never the rest of the line).
Writes: nothing except its own log.
Log: _System/logs/agent-status-log.md
Rules:
- Shows only dates and times, never log text, so private logs (ledger, money review, private) leak nothing.
- Skips logs from Claude skills (idea, new-agent) and its own log.
- Some agents only log when they had work (sorter with an empty inbox, catch-up with nothing missed), so an old date is not always a problem. The reply says so.
- Built 2026-11-15. AI Village "19 Village Status" can reuse the idea later (it uses the n8n API instead of logs).

## Prompt
None: code only.
