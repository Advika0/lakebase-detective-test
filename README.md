# 🕵️ The Lakebase Files · The Launch Night Leak

A detective game that teaches **Databricks Lakebase**. Hours before an AI startup's big launch,
its secret training data leaks online. You investigate using real Lakebase features.

- **Detective HQ** (this Databricks App): the story, your missions, riddles, hints, and an evidence board that fills up as you solve each stage.
- **Lakebase**: where you do the real detective work. You run every query and create every branch yourself.

| Stage | What you do | Lakebase skill |
|---|---|---|
| 1 · The Leak | Find which file leaked | SQL basics |
| 2 · The Gap | Recover deleted logs | **Point-in-time branch** |
| 3 · The Whispers | Search 400 chat messages by meaning | **pgvector** |
| 4 · The Theory | Test a theory without touching evidence | **Branching** |

Every player gets a **unique case** based on their username (different culprit, devices and IDs).
All companies, people and data are fictional.

## How to play (about 45-60 minutes)

**You need:** a Databricks **Free Edition** account with a **Lakebase** project.

1. **Create the app:** Databricks → **Apps** → **Create app** → **Create a custom app** → name it `detective-hq` →
   Git repository: this repo's URL, branch `main` → **Create**, then **Deploy**.
2. **Open the app.** A setup checklist guides you through the rest:
   - connect the app to your Lakebase
   - load the case (copy the setup file into the Lakebase SQL Editor and run it)
   - give the app permission (copy and run one short SQL)
   - create your case: `SELECT lumen.start_case('your_username');`
   - wait 1 minute, then `SELECT lumen.open_case();`
3. **Read the case briefing**, then follow the missions in the case folder.

Tips:
- Keep Detective HQ and Lakebase open in two browser tabs.
- **Write the SQL yourself.** Each step tells you which table and column to use. You can reveal the code for only **3 queries** in the whole case.
- Clear the SQL Editor before each new query. Submit answers on the **production** branch.
- Stuck? Use the hint buttons, or run `SELECT lumen.hint();`.
- 🧠 This case is for your learning: crack it yourself, without AI assistants.

## Files

| File | What it is |
|---|---|
| `app.py`, `app.yaml`, `requirements.txt`, `static/index.html` | The Detective HQ app |
| `setup/01_setup_case.sql` | The case: evidence tables and game engine, run inside Lakebase |
