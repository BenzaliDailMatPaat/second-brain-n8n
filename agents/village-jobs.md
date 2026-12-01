# Village Jobs (22)
Purpose: give a villager a job from the AI Village game (v2 Control): start one of four existing agents on demand.
Trigger: Webhook POST http://127.0.0.1:5678/webhook/village-job (from Godot, "Give a job" button) + Manual Test.
Brain: code only. The jobs themselves use their own brains (01/02 qwen3, 06 Sonnet, 07 Haiku) and their own caps.
Output: JSON reply to the webhook: ok, started, reply.
Reads: the n8n API (only to read the Sage's finished answer back from 07's "Build Answer" node).
Writes: nothing except its own log. The started agents write what they always write (notes, plan, Telegram).
Log: _System/logs/village-jobs-log.md (date | agent | job | started/refused). Never the question or topic.
Rules:
- Local only: same Funnel Guard as 19/21 (404 for proxied requests).
- Job board (nothing else can be started): Paladin = 01 Inbox Sorter (sort now), Bard = 02 Daily Planner (re-plan today, needs confirm because it overwrites today's plan), Mage = 06 Deep Research (topic needed, runs in the background, cap 8/day, one at a time), Sage = 07 Ask Notes (question needed, waits for the answer, cap 40/day).
- Input is one line, max 300 characters. Private commands (private:, money, ledger) are never offered.
- While a job runs, 19 Village Status shows the villager as "working".
- Retry (job "retry", added 2026-11-16): re-runs a sick villager's agent with the same input its failed run had. "Last Run" reads the newest execution from the n8n API; it only re-runs when that run's status is error/crashed, never a working agent. 06/07 get the old query from the failed run's trigger node; 01/02 just run again (no confirm needed, the failed plan wrote nothing). Cleric and demo failures can't retry.
- Built 2026-11-16 for AI Village v2.

## Prompt
None: code only.
