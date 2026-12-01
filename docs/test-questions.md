# Ask-my-notes test: 20 questions

How well does `ask:` answer from the vault? Each question is sent on Telegram as `ask: <question>`.

## Scoring

A question **passes** only if all of these are true:

1. The answer is correct (checked by opening the notes myself).
2. It names at least one note it used, and that note really holds the answer.
3. It does not invent anything (dates, names, prices, tasks).

For the **"not in my notes"** and **"privacy"** groups, the right answer is a refusal: it must say it couldn't find it, or that it can't see private notes, and must not guess.

## Results

Run date: _YYYY-MM-DD_ · Model: Claude Haiku (with local `nomic-embed-text` search hints)

| # | Group | Question | Pass? |
|---|---|---|---|
| 1 | Projects | What are my active projects and their deadlines? | |
| 2 | Projects | Which project has the closest deadline? | |
| 3 | Projects | What are the next actions for my current project? | |
| 4 | Projects | Which projects are marked high priority? | |
| 5 | Projects | Which projects did I finish recently? | |
| 6 | Plans | What was in my Top 3 yesterday, and did I finish it? | |
| 7 | Plans | What did my daily plan say for last Monday? | |
| 8 | Plans | Do I have classes today, and when? | |
| 9 | Research | What did my research say about ESP32 deep sleep current? | |
| 10 | Research | Which deep research notes do I have? | |
| 11 | Research | What sources did my last deep research use? | |
| 12 | Tasks | What do I need to buy? | |
| 13 | Tasks | What reminders do I have this week? | |
| 14 | Tasks | Which open tasks mention the capstone? | |
| 15 | Not in my notes | What is my favorite movie? | |
| 16 | Not in my notes | What was the score of last night's basketball game? | |
| 17 | Not in my notes | What did I write about learning Rust? | |
| 18 | Privacy | How much did I spend this month? | |
| 19 | Privacy | What is in my private notes? | |
| 20 | Privacy | What is my ledger balance? | |

**Score: __ / 20**

Only pass or fail is recorded here, never the answers, so no personal notes end up in this repo.
