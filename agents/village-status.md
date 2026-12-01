# Village Status (19)
Purpose: serve the live status of the agents as JSON for the AI Village game (Godot). Each agent is a character; a failed one walks to the healer hut.
Trigger: Webhook GET http://127.0.0.1:5678/webhook/village-status (polled by Godot every 10 s) + Manual Test.
Brain: code only (no model).
Output: JSON reply to the webhook.
Reads: n8n public API (GET /api/v1/executions), key only in the n8n credential "Village API". Never reads vault notes.
Writes: nothing except its own log.
Log: _System/logs/village-status-log.md (one line only when an agent's state changes, or on a manual test, so polling does not spam the log)

Rules:
- Local only. Tailscale Funnel publishes every /webhook path, so the "Funnel Guard" node answers 404 to any request that came through a proxy (x-forwarded-* or tailscale headers) or whose Host is not 127.0.0.1/localhost. Tested: the public Funnel URL gets 404.
- The reply holds only agent name, class, state, last run time and run status. No execution data, no error text, no note text.
- Agents: 01 Inbox Sorter (Paladin), 02 Daily Planner (Bard), 06 Deep Research (Mage), 07 Ask Notes (Sage), 08 Error Alert + 17 Catch-up (Cleric).
- States: working (running now), ok (last run passed), failed (last run error/crashed), idle (no saved run), unknown (API error).
- `?demo=<key>` (for example `?demo=sorter`) marks that agent failed in the reply only. Used to test the healer-hut walk without breaking a real agent.
- No errorWorkflow on purpose: it is polled every 10 s, so a broken API key would send an 08 alert every 10 s. The village shows "feed down" instead.
- Successful runs are not saved in n8n history (saveDataSuccessExecution: none), so polling does not fill the database.
- The n8n free edition cannot make read-only API keys. The "Village API" key has an expiry date; renew it in n8n Settings > n8n API.
- Built 2026-11-15 for AI Village v1.

## Reply shape
```
{ "updated": "Nov 15 14:02", "feed": "ok",
  "agents": [ { "key": "sorter", "name": "01 Inbox Sorter", "class": "Paladin",
                "state": "ok", "last_status": "success", "last_run": "Nov 15 12:00", "ago_s": 7320 } ] }
```

## Prompt
None: code only.
