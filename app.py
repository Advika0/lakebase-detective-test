"""Detective HQ · The Lakebase Files: The Launch Night Leak.

A Databricks App that shows the evidence board. It never runs the detective's
queries: players do all investigation in the Lakebase UI. The app only READS
their progress from Lakebase (lumen_engine.state) and reveals clues as they
solve each stage.
"""
import hashlib
import os

import psycopg
from flask import Flask, jsonify, request, send_from_directory

HERE = os.path.dirname(os.path.abspath(__file__))
app = Flask(__name__, static_folder=os.path.join(HERE, "static"), static_url_path="/static")
MANUAL = {}   # connection details typed into the setup screen (in memory; reset on restart)
SECRET = "vantorix-echo7"


# ----------------------------------------------------------------- connection
def client_id():
    return os.environ.get("DATABRICKS_CLIENT_ID", "")


def workspace_client():
    from databricks.sdk import WorkspaceClient
    return WorkspaceClient()


_HOST = None


def workspace_host():
    global _HOST
    if _HOST is not None:
        return _HOST
    _HOST = ""
    try:
        h = workspace_client().config.host or ""
        _HOST = h if h.startswith("http") else ("https://" + h if h else "")
    except Exception:  # noqa: BLE001
        pass
    return _HOST


def find_database():
    if os.environ.get("DEV_CONNINFO"):
        return {"host": "local test database", "endpoint": "local"}, "local", None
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
        return None, None, "The app could not see your Lakebase project automatically."
    except Exception as e:  # noqa: BLE001
        return None, None, f"Auto-discovery failed: {type(e).__name__}: {e}"


def connect(cfg):
    if os.environ.get("DEV_CONNINFO"):
        return psycopg.connect(os.environ["DEV_CONNINFO"], autocommit=True)
    token = workspace_client().postgres.generate_database_credential(endpoint=cfg["endpoint"]).token
    return psycopg.connect(host=cfg["host"], port=5432, dbname=os.environ.get("PGDATABASE", "databricks_postgres"),
                           user=client_id(), password=token, sslmode="require", connect_timeout=15, autocommit=True)


def grant_sql():
    cid = client_id() or "<APP_CLIENT_ID>"
    return f"""-- Lets Detective HQ read your case progress (run on the production branch)
CREATE EXTENSION IF NOT EXISTS databricks_auth;
DO $$ BEGIN PERFORM databricks_create_role('{cid}', 'SERVICE_PRINCIPAL'); EXCEPTION WHEN OTHERS THEN NULL; END $$;
GRANT CONNECT ON DATABASE databricks_postgres TO "{cid}";
GRANT USAGE ON SCHEMA lumen, lumen_engine TO "{cid}";
GRANT SELECT ON ALL TABLES IN SCHEMA lumen, lumen_engine TO "{cid}";"""


def proof_code(username, culprit, contaminated):
    code = "LB-" + hashlib.md5(f"{username.lower()}|{culprit}|{SECRET}".encode()).hexdigest()[:6].upper()
    return code + ("-C" if contaminated else "")


def iso(t):
    return t.isoformat() if t else None


# ----------------------------------------------------------------- API
@app.route("/api/state")
def api_state():
    out = {"host": workspace_host(), "client_id": client_id(), "grant_sql": grant_sql()}
    cfg, how, err = find_database()
    if not cfg:
        out.update(phase="find_db", error=err)
        return jsonify(out)
    out["db_host"], out["found_via"] = cfg["host"], how
    try:
        conn = connect(cfg)
    except Exception as e:  # noqa: BLE001
        out.update(phase="grant", error=f"{type(e).__name__}: {e}")
        return jsonify(out)
    try:
        with conn, conn.cursor() as cur:
            try:
                cur.execute("""SELECT username, generated_at, started_at, stage, s1_at, s2_at, s3_at, closed_at,
                                      wrong_answers, hints_used, contaminated FROM lumen_engine.state WHERE id = 1""")
                st = cur.fetchone()
            except Exception as e:  # noqa: BLE001
                msg = str(e).lower()
                out.update(phase="grant" if "permission" in msg else "load_case", error=f"{type(e).__name__}: {e}")
                return jsonify(out)
            if not st or not st[1]:
                out.update(phase="start_case")
                return jsonify(out)
            username, gen, started, stage, s1, s2, s3, closed, wrong, hints, contam = st
            out.update(username=username, generated_at=iso(gen), started_at=iso(started), stage=stage,
                       wrong=wrong, hints=hints, contaminated=contam, closed=bool(closed))
            if not started:
                out.update(phase="open_case")
                return jsonify(out)
            out["phase"] = "play"
            cur.execute("SELECT culprit_id, framed_id, herring_id, spare_device, gap_log_ids, badge_key, motive_msg_ids FROM lumen_engine.case_info")
            culprit, framed, herring, spare, gap, badge_key, motive = cur.fetchone()
            reveal = {}
            if stage >= 2:
                reveal.update(leaked="crown_jewels_v7", framed_account="nia.park", framed_id=framed)
            if stage >= 3:
                reveal.update(spare_device=spare, gap_ids=list(gap or []))
            if stage >= 4:
                cur.execute("SELECT m.message, m.sent_at, e.name FROM lumen.chat_messages m JOIN lumen.employees e ON e.employee_id = m.sender_id "
                            "WHERE m.msg_id = ANY(%s) ORDER BY m.sent_at", (list(motive or []),))
                rows = cur.fetchall()
                reveal.update(culprit_id=culprit, herring_id=herring, motive=[{"text": r[0], "at": r[1].strftime("%H:%M"), "who": r[2]} for r in rows])
            if closed:
                cur.execute("SELECT name FROM lumen.employees WHERE employee_id = %s", (culprit,))
                reveal.update(badge_event=badge_key, culprit_name=cur.fetchone()[0], proof=proof_code(username, culprit, contam))
            out["reveal"] = reveal
    finally:
        conn.close()
    return jsonify(out)


@app.route("/api/setup", methods=["POST"])
def api_setup():
    data = request.get_json(force=True, silent=True) or {}
    MANUAL["host"] = (data.get("host") or "").strip()
    MANUAL["endpoint"] = (data.get("endpoint") or "").strip()
    return jsonify(ok=True)


@app.route("/api/reset_connection", methods=["POST"])
def api_reset():
    MANUAL.clear()
    return jsonify(ok=True)


@app.route("/setup.sql")
def setup_sql():
    return send_from_directory(os.path.join(HERE, "setup"), "01_setup_case.sql", mimetype="text/plain")


@app.route("/")
def index():
    return send_from_directory(app.static_folder, "index.html")


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=int(os.environ.get("DATABRICKS_APP_PORT", 8000)))
