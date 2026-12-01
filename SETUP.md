# Setup

Second Brain runs on your own computer: n8n does the work, Ollama runs local models, Claude Code handles the harder questions, and you talk to it through a Telegram bot.

## What you need

- Docker Desktop
- [Ollama](https://ollama.com) running on the host, with two models:
  ```bash
  ollama pull qwen3:8b
  ollama pull nomic-embed-text
  ```
- A Telegram bot token (from @BotFather) and your own Telegram chat ID
- An Obsidian vault with these folders: `00-Inbox`, `10-Projects`, `20-Areas`, `30-Resources`, `40-Archive`, `Journal`, `Hobbies`, and `_System` (place the `agents/` and `templates/` folders of this repo inside `_System`)
- A Claude subscription for the `claude-runner` container (`claude setup-token`)
- A public HTTPS address for Telegram webhooks (Tailscale Funnel works well)

## Steps

1. Copy `harness/.env.example` to `harness/.env` and fill in every value.
2. Start the stack from the `harness` folder:
   ```bash
   docker compose up -d
   ```
3. Open n8n at http://localhost:5678 and create two credentials:
   - **Telegram API** with your bot token
   - **Google Calendar OAuth2** (only for workflow 02, the Daily Planner)
   - **n8n API** key (only for workflows 19 to 22, the AI Village)
4. Import each file in `workflows/` (Workflows → Import from file).
5. In every Telegram node, pick your Telegram credential and replace `YOUR_TELEGRAM_CHAT_ID` with your chat ID. In workflow 03, set the "only me" check (currently `0`) to your chat ID too, so the bot ignores strangers.
6. Activate the workflows, then send your bot `/help`.

## Not included

Workflows 09 (Private Ask), 10 (Ledger), 11 (Money Review) and 15 (Private Backup) handle private notes and money, so they are left out of this repo. Workflows 03, 13 and 14 still have the routes that call them; those branches do nothing until you add your own.

## Privacy design

- n8n and every container listen on `127.0.0.1` only.
- Claude reads the vault **read-only**; n8n does all writes.
- `20-Areas/Private`, the search index and the harness folder (with `.env`) are hidden from Claude by empty `tmpfs` mounts.
- Daily caps in `docker-compose.yml` limit how many cloud runs each feature can make.
