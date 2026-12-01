# Second Brain

A self-hosted AI assistant for an Obsidian notes vault, run from Telegram. Send it a thought, a question, a picture or a research topic, and it files, answers, plans or researches for you, using local models first and Claude only when a job needs more power.

It runs on one laptop: **n8n** for the 18 workflows, **Ollama** (`qwen3:8b` and `nomic-embed-text`) for local AI, **Claude Code** in a locked-down container for the harder jobs, and **SearXNG** for private web search.

▶️ **Demo (2 min):** _video link coming soon_

📊 **Ask-my-notes accuracy:** _score coming soon_ on 20 test questions ([test sheet](docs/test-questions.md))

## What it does

| You send on Telegram | What happens | Brain |
|---|---|---|
| Any text | Saved as a note in the inbox, or set as a reminder if it has a date ("remind me Friday to…") | qwen3 (local) |
| `ask: what's due this week?` | Finds the right notes by meaning, then answers with the note names it used | nomic-embed (local) + Claude Haiku |
| `research: esp32 deep sleep current` | Quick web search, summary with numbered sources, saved as a note | SearXNG + qwen3 (local) |
| `deep: best budget multimeter` | Multi-source web research in the background, saved as a note | Claude Sonnet |
| A picture | Described and saved as a searchable note (text in the picture is copied out) | Claude Haiku |
| `done: weather bot` | Ticks off the matching task or closes the project | code only |
| `review: week` | Weekly review of wins, slipped tasks and deadlines | Claude Sonnet |
| `status`, `help` | Last run of every agent, or the command cheat sheet | code only |

**On a schedule:**

| When | What |
|---|---|
| 06:00 daily | **Daily Planner** writes today's plan: Top 3 tasks placed into free time between classes and calendar events |
| 12:00 and 21:00 | **Inbox Sorter** moves new notes into the right folder with tags |
| 12:00 daily | **Reminders** sends anything due today |
| Sunday 12:15 | **Weekly Review** |
| Every 20 min | **Catch-up** starts any scheduled job that was missed while the laptop was asleep |
| On any crash | **Error Alert** sends the failed workflow, node and error to Telegram |

**AI Village (optional):** workflows 19 to 22 feed a small [Godot game](https://github.com/BenzaliDailMatPaat/ai-village) where each agent is a villager. A failed agent walks to the healer hut, and you can talk to it to hear what broke and how to fix it.

## How it works

```mermaid
flowchart LR
    TG["📱 Telegram"] --> R["03 Telegram Inbox<br/>(router)"]

    R -->|text| INBOX["00-Inbox note<br/>or reminder"]
    R -->|"ask:"| SEARCH["12 Notes Search<br/>local embeddings"] --> ASK["07 Ask Notes"]
    R -->|"research:"| RES["05 Research"]
    R -->|"deep:"| DEEP["06 Deep Research"]
    R -->|picture| PIC["14 Picture Notes"]
    R -->|"done: / review: / status / help"| CMD["16 / 13 / 20 / 18"]

    subgraph LOCAL["Runs locally"]
        OLL["Ollama<br/>qwen3:8b · nomic-embed-text"]
        SX["SearXNG"]
    end

    subgraph RUNNER["claude-runner container<br/>(read-only vault, daily caps)"]
        CL["Claude Code<br/>Haiku · Sonnet"]
    end

    INBOX --> OLL
    SEARCH --> OLL
    RES --> SX
    RES --> OLL
    ASK --> CL
    DEEP --> CL
    PIC --> CL

    CRON["⏰ Schedules<br/>01 Sorter · 02 Planner · 04 Reminders<br/>13 Weekly · 17 Catch-up"] --> VAULT
    INBOX --> VAULT[("Obsidian vault")]
    CL -. reads only .-> VAULT
    ALERT["08 Error Alert"] --> TG
```

Each workflow's prompt lives in [`agents/`](agents) as a plain Markdown file, so a prompt can be changed in Obsidian without touching n8n.

## Privacy and safety by design

- **Local first.** Sorting, routing, quick research and note search run on Ollama. Nothing leaves the laptop for those.
- **Claude can only read.** The vault is mounted read-only in the Claude container. n8n does every write.
- **Private folders are invisible to Claude.** `20-Areas/Private`, the search index and the folder holding `.env` are covered by empty `tmpfs` mounts inside the container.
- **Limited tools.** Each Claude job gets only the tools it needs (for example `Read, Grep, Glob` for questions, `WebSearch, WebFetch` for research), with no shell and no file edits.
- **Daily caps and timeouts** on every Claude job, so a loop or a flood of messages can't run up usage.
- **Only the owner is answered.** The router ignores every Telegram chat except the owner's.
- **Webhooks for the game are local-only.** A "Funnel Guard" node returns 404 to any request that comes through the public tunnel.
- **Ports bind to `127.0.0.1`**, never the whole network.

Private and money features (private notes, an expense ledger, a monthly money review, a nightly private backup) exist in the original build but are **not included** in this repo.

## Setup

See [SETUP.md](SETUP.md). In short: fill in `harness/.env`, run `docker compose up -d`, import the workflows into n8n, and add your Telegram bot and chat ID.

## Tech stack

n8n · Docker Compose · Ollama (qwen3:8b, nomic-embed-text) · Claude Code (Haiku, Sonnet) · SearXNG · Telegram Bot API · Google Calendar API · Obsidian · Tailscale Funnel · Godot (AI Village)

## Repo layout

```
workflows/    18 n8n workflow exports (import into n8n)
agents/       one prompt/spec file per agent
harness/      docker-compose.yml, claude-runner container, SearXNG settings, .env.example
templates/    Obsidian note templates (project, idea)
docs/         test questions and results
```
