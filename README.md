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

## Set up, step by step (about 10 minutes)

Do these steps **in this order**. Each one tells you what you should see before you move on.

### Step 1 · Sign in to Databricks Free Edition
1. Go to https://www.databricks.com/learn/free-edition and sign in (or sign up, it's free).
2. ✅ You should see your workspace home page.

### Step 2 · Create your Lakebase project (the game does NOT create it for you)
1. Click the **app switcher** (the grid icon ▦ in the **top-right** corner of the page).
2. Click **Lakebase Postgres**.
3. Click **New project**.
4. Name it **`lakebase-files`** and click **Create**.
5. Wait about **1 minute** until the project shows as ready.
6. ✅ You should see your project, with a branch called **production**.

> Free Edition allows **one** Lakebase project. If you already have one, you can use it and skip this step.

### Step 3 · Create the Detective HQ app
1. Click the **app switcher** (▦, top right) again and go back to your workspace.
2. In the left sidebar, click **Compute**, then the **Apps** tab.
3. Click **Create app** → **Create a custom app**.
4. Name it **`detective-hq`**.
5. For the source, choose **Git repository** and paste this repo's URL: `https://github.com/Advika0/lakebase-detective-test`, branch **`main`**.
6. Click **Create**. When the app is created, click **Deploy**.
7. Wait about **2 to 3 minutes**. ✅ The app's status should say **Running**.

> Free Edition allows **3 apps**. If you already have 3, delete one first (Compute → Apps → ⋮ → Delete).

### Step 4 · Open the app and follow its setup checklist
1. On the app's page, click the app's **URL** to open it.
2. Detective HQ shows a **setup checklist**. It finds your Lakebase project from Step 2 automatically.
   - It says it can't find a project? Make sure Step 2 is finished (the project is ready), then click **🔄 Check again**.
3. Follow the checklist. Every step has a **Copy** button, and you run each command in the **Lakebase SQL Editor** (in your Lakebase project, branch **production**, database **databricks_postgres**):
   1. **Load the case:** copy the setup file, paste it into the SQL Editor, click **Run**. ✅ You'll see 2 results; the second says "✅ Vantorix AI is ready".
   2. **Give Detective HQ permission:** copy the short permission SQL and run it.
   3. **Create your case:** type your Community username, then run `SELECT lumen.start_case('your_username');`
   4. **Wait 1 minute**, then run `SELECT lumen.open_case();`
4. ✅ Detective HQ opens your **case briefing**. Read it, then follow the missions in the case folder on the right.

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
