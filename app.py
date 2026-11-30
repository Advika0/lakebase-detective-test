"""The Lakebase Files - setup test app ("Hello, Detective").

Goal of this test: find out how easy it is for a player to launch an app in
Free Edition and connect it to their own Lakebase. The app walks them through
setup step by step and shows exactly what worked and what didn't.
"""
import os
import traceback

import psycopg
from flask import Flask, redirect, render_template_string, request, url_for

app = Flask(__name__)

# Connection details typed into the setup form (kept in memory; reset on app restart)
MANUAL = {}


def client_id():
    return os.environ.get("DATABRICKS_CLIENT_ID", "")


def workspace_client():
    from databricks.sdk import WorkspaceClient
    return WorkspaceClient()


def find_database():
    """Return (config, how_found, error). Tries env vars, then the setup form, then auto-discovery."""
    if os.environ.get("PGHOST") and os.environ.get("ENDPOINT_NAME"):
        return {"host": os.environ["PGHOST"], "endpoint": os.environ["ENDPOINT_NAME"]}, "app settings", None
    if MANUAL.get("host") and MANUAL.get("endpoint"):
        return dict(MANUAL), "setup form", None
    try:
        w = workspace_client()
        for project in w.postgres.list_projects():
            for branch in w.postgres.list_branches(parent=project.name):
                if not (branch.status and branch.status.default):
                    continue
                for ep in w.postgres.list_endpoints(parent=branch.name):
                    etype = str(getattr(ep.status, "endpoint_type", "") or "")
                    host = getattr(getattr(ep.status, "hosts", None), "host", None)
                    if host and "READ_ONLY" not in etype:
                        return {"host": host, "endpoint": ep.name}, "auto-discovery", None
        return None, None, "The app could not see any Lakebase project (it may not have permission to look)."
    except Exception as e:  # noqa: BLE001
        return None, None, f"Auto-discovery failed: {type(e).__name__}: {e}"


def connect(cfg):
    if os.environ.get("DEV_CONNINFO"):  # local testing only
        return psycopg.connect(os.environ["DEV_CONNINFO"])
    token = workspace_client().postgres.generate_database_credential(endpoint=cfg["endpoint"]).token
    return psycopg.connect(
        host=cfg["host"], port=5432, dbname=os.environ.get("PGDATABASE", "databricks_postgres"),
        user=client_id(), password=token, sslmode="require", connect_timeout=15,
    )


def grant_sql(cid):
    cid = cid or "<APP_CLIENT_ID>"
    return f"""-- Lets the Detective HQ app read your case (run once, on the production branch)
CREATE EXTENSION IF NOT EXISTS databricks_auth;
SELECT databricks_create_role('{cid}', 'SERVICE_PRINCIPAL');
GRANT CONNECT ON DATABASE databricks_postgres TO "{cid}";
GRANT USAGE ON SCHEMA lumen, lumen_engine TO "{cid}";
GRANT SELECT ON ALL TABLES IN SCHEMA lumen TO "{cid}";
GRANT SELECT ON ALL TABLES IN SCHEMA lumen_engine TO "{cid}";"""


@app.route("/", methods=["GET"])
def home():
    steps, staff, detective, raw = [], [], None, []
    steps.append(("ok", "The app is running", "You launched Detective HQ in your workspace. 🎉"))

    cfg, how, err = find_database()
    if cfg:
        steps.append(("ok", "Found your Lakebase database", f"Found via {how}: {cfg['host']}"))
    else:
        steps.append(("todo", "Tell the app where your Lakebase is", "Fill in the short form below."))
        raw.append(err)

    db_ok = False
    if cfg:
        try:
            with connect(cfg) as conn, conn.cursor() as cur:
                cur.execute("SELECT 1")
            db_ok = True
            steps.append(("ok", "Connected to your database", "The app signed in to Lakebase securely."))
        except Exception as e:  # noqa: BLE001
            steps.append(("todo", "Give the app permission",
                          "Copy the SQL below and run it in your Lakebase SQL editor, then refresh this page."))
            raw.append(f"Connect failed: {type(e).__name__}: {e}")

    if db_ok:
        try:
            with connect(cfg) as conn, conn.cursor() as cur:
                cur.execute("SELECT staff_id, name, role FROM lumen.staff ORDER BY staff_id")
                staff = cur.fetchall()
                cur.execute("SELECT username FROM lumen_engine.state")
                row = cur.fetchone()
                detective = row[0] if row else None
            steps.append(("ok", "Opened your case file", f"{len(staff)} suspects loaded from your own database."))
        except Exception as e:  # noqa: BLE001
            steps.append(("todo", "Load the case", "Run 01_setup_case.sql in Lakebase first, then the permission SQL."))
            raw.append(f"Read failed: {type(e).__name__}: {e}")

    return render_template_string(PAGE, steps=steps, staff=staff, detective=detective, raw=raw,
                                  need_form=cfg is None, need_grant=bool(cfg) and not db_ok,
                                  grant=grant_sql(client_id()), cid=client_id() or "(not available)",
                                  all_ok=bool(staff))


@app.route("/setup", methods=["POST"])
def setup():
    MANUAL["host"] = request.form.get("host", "").strip()
    MANUAL["endpoint"] = request.form.get("endpoint", "").strip()
    return redirect(url_for("home"))


@app.route("/reset", methods=["POST"])
def reset():
    MANUAL.clear()
    return redirect(url_for("home"))


PAGE = """<!doctype html><html><head><meta charset="utf-8"><title>Detective HQ</title>
<meta name="viewport" content="width=device-width, initial-scale=1">
<style>
 body{margin:0;font-family:-apple-system,BlinkMacSystemFont,'Segoe UI',Helvetica,Arial,sans-serif;background:#FAFAF7;color:#1D2533}
 header{background:linear-gradient(135deg,#0B1F3A,#13305A);color:#fff;padding:48px 24px}
 .w{max-width:880px;margin:0 auto}
 .eb{color:#C9A227;letter-spacing:.16em;font-size:12px;font-weight:700;text-transform:uppercase}
 h1{font-size:40px;margin:10px 0 6px} header p{color:#D5DDEA;margin:0;font-size:17px}
 main{padding:32px 24px}
 .card{background:#fff;border:1px solid #E6E3DA;border-radius:16px;padding:22px 24px;margin-bottom:18px}
 h2{color:#0B1F3A;font-size:20px;margin:0 0 14px}
 .step{display:flex;gap:14px;padding:10px 0;border-top:1px solid #F0EEE7} .step:first-of-type{border-top:none}
 .dot{width:28px;height:28px;border-radius:50%;flex:none;display:flex;align-items:center;justify-content:center;font-weight:800;font-size:14px}
 .ok .dot{background:#E3F2EA;color:#2E7D5B} .todo .dot{background:#FCF1DC;color:#B7791F}
 .step b{display:block;color:#0B1F3A} .step span{color:#5E6878;font-size:14px;word-break:break-all}
 label{display:block;font-size:13px;color:#5E6878;margin:12px 0 4px}
 input{width:100%;box-sizing:border-box;padding:10px 12px;border:1px solid #E6E3DA;border-radius:8px;font-size:14px}
 button{margin-top:14px;background:#0B1F3A;color:#fff;border:none;border-radius:10px;padding:10px 18px;font-weight:600;cursor:pointer}
 pre{background:#0E1726;color:#D7E0EE;padding:16px;border-radius:12px;overflow-x:auto;font-size:13px;line-height:1.6}
 .hint{background:#F5EBC8;border-left:4px solid #C9A227;border-radius:8px;padding:12px 16px;font-size:14px;color:#4A3B0B}
 .grid{display:grid;grid-template-columns:repeat(3,1fr);gap:12px}
 .sus{border:1px solid #E6E3DA;border-radius:12px;padding:14px;text-align:center}
 .sus .f{font-size:30px} .sus b{display:block;color:#0B1F3A} .sus span{font-size:13px;color:#5E6878}
 details{font-size:13px;color:#5E6878} details pre{font-size:12px}
</style></head><body>
<header><div class="w"><div class="eb">The Lakebase Files · Setup test</div>
<h1>🕵️ Detective HQ</h1>
<p>{% if all_ok %}Welcome{% if detective %}, detective <b>{{ detective }}</b>{% endif %}. Your case file is open.{% else %}Let's get your HQ connected to your case. Follow the steps below.{% endif %}</p>
</div></header>
<main class="w">
 <div class="card"><h2>Setup checklist</h2>
 {% for status, title, text in steps %}
  <div class="step {{ status }}"><div class="dot">{{ '✓' if status=='ok' else '!' }}</div><div><b>{{ title }}</b><span>{{ text }}</span></div></div>
 {% endfor %}
 </div>

 {% if need_form %}
 <div class="card"><h2>📍 Where is your Lakebase?</h2>
  <div class="hint">In Lakebase, open your project. <b>Host:</b> click <b>Connect</b> → <b>Parameters only</b> → copy <b>PGHOST</b>.
  <b>Endpoint:</b> go to your branch's <b>Computes</b> tab → <b>Get ID</b> → <b>Copy resource name</b>.</div>
  <form method="post" action="/setup">
   <label>Host (looks like ep-xxxx.database....databricks.com)</label><input name="host" required>
   <label>Endpoint resource name (looks like projects/.../branches/.../endpoints/...)</label><input name="endpoint" required>
   <button type="submit">Connect my HQ</button>
  </form></div>
 {% endif %}

 {% if need_grant %}
 <div class="card"><h2>🔑 Give the app permission</h2>
  <p style="color:#5E6878;margin-top:0">Your app has its own ID: <code>{{ cid }}</code>. Paste this into your Lakebase SQL editor (production branch), click Run, then refresh this page.</p>
  <pre>{{ grant }}</pre>
  <form method="post" action="/reset"><button type="submit" style="background:#fff;color:#0B1F3A;border:1px solid #E6E3DA">Re-enter connection details</button></form>
 </div>
 {% endif %}

 {% if staff %}
 <div class="card"><h2>🗂️ The suspects (read live from your Lakebase)</h2>
  <div class="grid">{% for sid, name, role in staff %}
   <div class="sus"><div class="f">🧑‍💼</div><b>{{ name }}</b><span>{{ role }}</span></div>{% endfor %}</div>
 </div>
 <div class="hint">✅ Setup test passed! Please tell Claude how long this took and which steps were confusing.</div>
 {% endif %}

 {% if raw %}<details style="margin-top:18px"><summary>Technical details (for Claude)</summary><pre>{% for r in raw %}{{ r }}
{% endfor %}</pre></details>{% endif %}
</main></body></html>"""


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=int(os.environ.get("DATABRICKS_APP_PORT", 8000)))
