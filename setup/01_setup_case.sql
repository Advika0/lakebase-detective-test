-- =====================================================================
--  THE LAKEBASE FILES · Case 001: THE LAUNCH NIGHT LEAK
--  Game engine + evidence. Run this WHOLE file once in your Lakebase
--  SQL Editor (branch: production, database: databricks_postgres).
--
--  Then, as separate queries:
--     1.  SELECT lumen.start_case('your_community_username');
--     2.  wait about 1 minute
--     3.  SELECT lumen.open_case();
--  Detective HQ (the game app) guides you from there.
--
--  All companies, people and data in this case are fictional.
-- =====================================================================

-- Everything below runs as ONE block, so the SQL Editor shows just 2 results.
DO $setup$
BEGIN
PERFORM set_config('client_min_messages', 'warning', true);   -- hide harmless 'does not exist, skipping' notices

DROP SCHEMA IF EXISTS lumen CASCADE;
DROP SCHEMA IF EXISTS lumen_engine CASCADE;
CREATE SCHEMA lumen;          -- the evidence: explore this
CREATE SCHEMA lumen_engine;   -- the game engine: no need to look here

-- Meaning search (pgvector) if available; otherwise a built-in fallback
BEGIN CREATE EXTENSION IF NOT EXISTS vector; EXCEPTION WHEN OTHERS THEN NULL; END;

-- ---------------------------------------------------------------------
--  EVIDENCE TABLES (filled by lumen.start_case)
-- ---------------------------------------------------------------------
CREATE TABLE lumen.employees (employee_id TEXT PRIMARY KEY, name TEXT, role TEXT, team TEXT, access_level TEXT, laptop TEXT);
CREATE TABLE lumen.devices (device_id TEXT PRIMARY KEY, device_type TEXT, location TEXT, assigned_to TEXT, note TEXT);
CREATE TABLE lumen.accounts (account TEXT PRIMARY KEY, owner_id TEXT, account_type TEXT, last_password_reset TIMESTAMP, reset_via TEXT);
CREATE TABLE lumen.data_assets (asset_id TEXT PRIMARY KEY, name TEXT, kind TEXT, size_gb NUMERIC(6,1), fingerprint TEXT, sensitivity TEXT);
CREATE TABLE lumen.security_alerts (alert_id TEXT PRIMARY KEY, alert_time TIMESTAMP, source TEXT, message TEXT);
CREATE TABLE lumen.access_log (log_id TEXT PRIMARY KEY, event_time TIMESTAMP, account TEXT, asset_id TEXT, action TEXT, device_id TEXT);
CREATE TABLE lumen.chat_messages (msg_id TEXT PRIMARY KEY, sent_at TIMESTAMP, sender_id TEXT, channel TEXT, message TEXT, meaning FLOAT8[]);

-- ---------------------------------------------------------------------
--  ENGINE TABLES
-- ---------------------------------------------------------------------
CREATE TABLE lumen_engine.state (
  id INT PRIMARY KEY DEFAULT 1 CHECK (id = 1),
  setup_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  username TEXT, generated_at TIMESTAMPTZ, started_at TIMESTAMPTZ,
  stage INT NOT NULL DEFAULT 0,
  s1_at TIMESTAMPTZ, s2_at TIMESTAMPTZ, s3_at TIMESTAMPTZ, closed_at TIMESTAMPTZ,
  wrong_answers INT NOT NULL DEFAULT 0, hints_used INT NOT NULL DEFAULT 0,
  contaminated BOOLEAN NOT NULL DEFAULT false, replay_at TIMESTAMPTZ
);
INSERT INTO lumen_engine.state (id) VALUES (1);
CREATE TABLE lumen_engine.case_info (id INT PRIMARY KEY DEFAULT 1, culprit_id TEXT, framed_id TEXT, herring_id TEXT, spare_device TEXT,
  leaked_asset TEXT, gap_log_ids TEXT[], badge_key TEXT, badge_prep TEXT, motive_msg_ids TEXT[], has_pgvector BOOLEAN);
CREATE TABLE lumen_engine.badge_events (event_id TEXT PRIMARY KEY, event_time TIMESTAMP, employee_id TEXT, device_id TEXT, action TEXT);
CREATE TABLE lumen_engine.vocab (word TEXT PRIMARY KEY, v FLOAT8[]);
CREATE TABLE lumen_engine.templates (tid INT PRIMARY KEY, message TEXT, v FLOAT8[]);

-- meaning dimensions: [money, leaving, secrecy, data, launch, tired, food, team]
INSERT INTO lumen_engine.vocab VALUES
 ('money','{1,0,0,0,0,0,0,0}'),('pay','{1,0,0,0,0,0,0,0}'),('paid','{1,0,0,0,0,0,0,0}'),('paying','{1,0,0,0,0,0,0,0}'),('price','{1,0,0,0,0,0,0,0}'),
 ('sell','{1,0,.3,.3,0,0,0,0}'),('selling','{1,0,.3,.3,0,0,0,0}'),('sold','{1,0,.3,.3,0,0,0,0}'),('buy','{1,0,0,0,0,0,0,0}'),('buyer','{1,0,.3,.2,0,0,0,0}'),
 ('cash','{1,0,0,0,0,0,0,0}'),('worth','{.9,0,0,0,0,0,0,0}'),('deal','{.8,0,.3,0,0,0,0,0}'),('bribe','{1,0,.6,0,0,0,0,0}'),('rich','{.9,0,0,0,0,0,0,0}'),
 ('generous','{.8,0,0,0,0,0,0,0}'),('reward','{.8,0,0,0,0,0,0,0}'),('profit','{1,0,0,0,0,0,0,0}'),
 ('leave','{0,1,0,0,0,0,0,0}'),('leaving','{0,1,0,0,0,0,0,0}'),('quit','{0,1,0,0,0,0,0,0}'),('resign','{0,1,0,0,0,0,0,0}'),('job','{.2,.8,0,0,0,0,0,0}'),
 ('offer','{.4,.7,0,0,0,0,0,0}'),('exit','{0,.9,.2,0,0,0,0,0}'),('goodbye','{0,.9,0,0,0,0,0,.2}'),('new','{0,.4,0,0,0,0,0,0}'),
 ('secret','{0,0,1,0,0,0,0,0}'),('secrets','{0,0,1,.3,0,0,0,0}'),('quiet','{0,0,.8,0,0,0,0,0}'),('hide','{0,0,1,0,0,0,0,0}'),('hidden','{0,0,1,0,0,0,0,0}'),
 ('delete','{0,0,.9,.3,0,0,0,0}'),('deleted','{0,0,.9,.3,0,0,0,0}'),('cover','{0,0,.9,0,0,0,0,0}'),('nobody','{0,0,.8,0,0,0,0,0}'),('wipe','{0,0,.9,.3,0,0,0,0}'),
 ('erase','{0,0,.9,.3,0,0,0,0}'),('cleanup','{0,0,.8,.3,0,0,0,0}'),('logs','{0,0,.5,.5,0,0,0,0}'),('anonymous','{0,0,.9,0,0,0,0,0}'),('leak','{.3,0,.7,.8,0,0,0,0}'),
 ('data','{0,0,0,1,0,0,0,0}'),('dataset','{0,0,0,1,0,0,0,0}'),('training','{0,0,0,.9,.1,0,0,0}'),('file','{0,0,0,.9,0,0,0,0}'),('files','{0,0,0,.9,0,0,0,0}'),
 ('download','{0,0,.1,.9,0,0,0,0}'),('copy','{0,0,.2,.9,0,0,0,0}'),('upload','{0,0,0,.9,0,0,0,0}'),('export','{0,0,.2,.9,0,0,0,0}'),('model','{0,0,0,.7,.4,0,0,0}'),
 ('launch','{0,0,0,0,1,0,0,0}'),('keynote','{0,0,0,0,1,0,0,0}'),('demo','{0,0,0,0,1,0,0,0}'),('slides','{0,0,0,0,.9,0,0,0}'),('release','{0,0,0,0,.9,0,0,0}'),('press','{0,0,.2,0,.8,0,0,0}'),
 ('tired','{0,0,0,0,0,1,0,0}'),('sleep','{0,0,0,0,0,1,0,0}'),('exhausted','{0,.2,0,0,0,1,0,0}'),('coffee','{0,0,0,0,0,.6,.5,0}'),('nap','{0,0,0,0,0,1,0,0}'),
 ('food','{0,0,0,0,0,0,1,0}'),('pizza','{0,0,0,0,0,0,1,0}'),('dinner','{0,0,0,0,0,0,1,0}'),('snacks','{0,0,0,0,0,0,1,0}'),('hungry','{0,0,0,0,0,0,1,0}'),
 ('team','{0,0,0,0,0,0,0,1}'),('friends','{0,0,0,0,0,0,0,1}'),('party','{0,0,0,0,0,0,.3,1}'),('fun','{0,0,0,0,0,0,0,1}'),('nervous','{0,0,0,0,.4,.3,0,.5}');

INSERT INTO lumen_engine.templates VALUES
 (1,'Keynote deck v12 is up, please review before 4am','{0,0,0,0,.9,.1,0,.1}'),
 (2,'Who''s ordering dinner? Pizza again?','{0,0,0,0,0,0,.9,.4}'),
 (3,'Eval scores look stable on the new checkpoint','{0,0,0,.6,.5,0,0,0}'),
 (4,'Demo environment is green again','{0,0,0,0,.8,0,0,.1}'),
 (5,'Can someone restart the staging cluster?','{0,0,0,.3,.4,0,0,.1}'),
 (6,'Coffee machine on the 3rd floor is broken AGAIN','{0,0,0,0,0,.6,.4,.1}'),
 (7,'Running the final regression tests now','{0,0,0,.3,.6,0,0,0}'),
 (8,'I''ll be online till 2, ping me if needed','{0,0,0,0,.1,.5,0,.4}'),
 (9,'Merged the latency fix, thanks all','{0,0,0,.1,.5,0,0,.3}'),
 (10,'Love this team, we''re going to crush tomorrow','{0,0,0,0,.5,0,0,.9}'),
 (11,'Need a nap but the slides still need fixing','{0,0,0,0,.4,.8,0,0}'),
 (12,'Snacks in the kitchen, come grab some','{0,0,0,0,0,0,.8,.5}'),
 (13,'Benchmark table updated in the launch doc','{0,0,0,.6,.4,0,0,0}'),
 (14,'Press embargo lifts at 9:05 sharp','{0,0,.3,0,.8,0,0,0}'),
 (15,'Anyone seen my charger?','{0,0,0,0,0,.1,0,.4}'),
 (16,'Uploading the model card to the website','{0,0,0,.5,.6,0,0,0}'),
 (17,'Rehearsal in room B at 1am, don''t be late','{0,0,0,0,.8,.2,0,.3}'),
 (18,'These GPU bills are wild this month','{.25,0,0,.25,.2,0,0,.5}'),
 (19,'Marketing wants a fun tagline for ECHO-7','{0,0,0,0,.6,0,0,.4}'),
 (20,'Water refill run, anyone?','{0,0,0,0,0,.1,.4,.4}'),
 (21,'Logging off for 20 minutes to stretch','{0,0,0,0,0,.7,0,.1}'),
 (22,'Investor update goes out right after the launch','{.3,0,.1,0,.6,0,0,.2}'),
 (23,'Fixed the typo on slide 31','{0,0,0,0,.6,0,0,0}'),
 (24,'Who has access to the press kit folder?','{0,0,.2,.3,.5,0,0,0}'),
 (25,'Ordering more cold brew for the night shift','{0,0,0,0,0,.5,.6,.2}');

-- ---------------------------------------------------------------------
--  HELPERS
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION lumen_engine.h(t TEXT) RETURNS INT LANGUAGE sql IMMUTABLE AS
$$ SELECT ('x' || substr(md5(t), 1, 7))::bit(28)::int $$;

CREATE OR REPLACE FUNCTION lumen_engine.ts(hhmm TEXT) RETURNS TIMESTAMP LANGUAGE sql IMMUTABLE AS
$$ SELECT CASE WHEN hhmm >= '12:00' THEN TIMESTAMP '2027-04-20 00:00' ELSE TIMESTAMP '2027-04-21 00:00' END + hhmm::time $$;

CREATE OR REPLACE FUNCTION lumen_engine.cosdist(a FLOAT8[], b FLOAT8[]) RETURNS FLOAT8 LANGUAGE sql IMMUTABLE AS $$
  SELECT 1 - (SELECT sum(x*y) FROM unnest(a,b) AS t(x,y))
           / NULLIF(sqrt((SELECT sum(x*x) FROM unnest(a) x)) * sqrt((SELECT sum(y*y) FROM unnest(b) y)), 0)
$$;

-- Turns a phrase into a meaning vector (simplified 8-dimension embedding)
CREATE OR REPLACE FUNCTION lumen.meaning(phrase TEXT) RETURNS FLOAT8[] LANGUAGE sql STABLE AS $$
  SELECT CASE WHEN count(*) = 0 THEN NULL ELSE ARRAY[sum(v[1]),sum(v[2]),sum(v[3]),sum(v[4]),sum(v[5]),sum(v[6]),sum(v[7]),sum(v[8])] END
  FROM lumen_engine.vocab WHERE word = ANY (regexp_split_to_array(lower(phrase), '[^a-z]+'))
$$;

CREATE OR REPLACE FUNCTION lumen_engine.say(t TEXT) RETURNS TEXT LANGUAGE sql IMMUTABLE AS $$ SELECT t $$;

-- ---------------------------------------------------------------------
--  STEP 1 · Generate a unique case for this detective
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION lumen.start_case(p_username TEXT) RETURNS TEXT LANGUAGE plpgsql AS $fn$
DECLARE
  st lumen_engine.state; u TEXT; cands TEXT[] := ARRAY['E-1003','E-1005','E-1002'];
  culprit TEXT; spare TEXT; lb INT; bk TEXT; bp TEXT; gap TEXT[]; motive TEXT[] := ARRAY[]::TEXT[];
  pgv BOOLEAN; c TEXT; i INT;
BEGIN
  SELECT * INTO st FROM lumen_engine.state;
  IF st.generated_at IS NOT NULL THEN
    RETURN 'Your case already exists for ' || st.username || '.' || chr(10) || '⬅️ Go back to Detective HQ.';
  END IF;
  IF p_username IS NULL OR length(trim(p_username)) < 2 THEN
    RETURN 'Please use your Community username, for example: SELECT lumen.start_case(''data_detective'');';
  END IF;
  u := lower(trim(p_username));
  culprit := cands[1 + lumen_engine.h(u || '|culprit') % 3];
  spare := 'DEV-LT-' || lpad((20 + lumen_engine.h(u || '|dev') % 70)::text, 2, '0');
  lb := 4100 + lumen_engine.h(u || '|log') % 5000;
  bk := 'BU-' || (2000 + lumen_engine.h(u || '|bk') % 7000);
  bp := 'BU-' || (2000 + (lumen_engine.h(u || '|bk') + 37) % 7000);
  gap := ARRAY['AL-' || (lb+1), 'AL-' || (lb+2), 'AL-' || (lb+3)];
  pgv := EXISTS (SELECT 1 FROM pg_extension WHERE extname = 'vector');

  INSERT INTO lumen.employees VALUES
   ('E-1001','Dev Mehta','Lead ML Engineer','ML','high','DEV-LT-01'),
   ('E-1002','Sofia Reyes','VP Product','Product','medium','DEV-LT-02'),
   ('E-1003','Liam Chen','DevOps Engineer','Platform','admin','DEV-LT-03'),
   ('E-1004','Aisha Bello','Data Scientist','ML','high','DEV-LT-04'),
   ('E-1005','Tom Weller','Co-founder & CTO','Leadership','admin','DEV-LT-05'),
   ('E-1006','Nia Park','ML Intern','ML','low','DEV-LT-06'),
   ('E-1007','Priya Nair','Product Designer','Product','medium','DEV-LT-07'),
   ('E-1008','Omar Haddad','Marketing Lead','Marketing','low','DEV-LT-08'),
   ('E-1009','Lena Fischer','QA Engineer','Platform','medium','DEV-LT-09'),
   ('E-1010','Jordan Vale','Chief Security Officer','Security','admin','DEV-LT-10');

  INSERT INTO lumen.devices SELECT laptop, 'Laptop', 'Assigned', employee_id, NULL FROM lumen.employees;
  INSERT INTO lumen.devices VALUES (spare, 'Laptop', 'Server room', NULL, 'Spare machine. Not assigned to anyone.');

  INSERT INTO lumen.accounts VALUES
   ('dev.mehta','E-1001','user',lumen_engine.ts('09:12'),'self-service'),('sofia.reyes','E-1002','user',lumen_engine.ts('14:40'),'self-service'),
   ('liam.chen','E-1003','user',lumen_engine.ts('10:05'),'self-service'),('aisha.bello','E-1004','user',lumen_engine.ts('16:22'),'self-service'),
   ('tom.weller','E-1005','user',lumen_engine.ts('11:31'),'self-service'),('nia.park','E-1006','user',lumen_engine.ts('01:41'),'it-admin (shared admin account)'),
   ('priya.nair','E-1007','user',lumen_engine.ts('13:03'),'self-service'),('omar.haddad','E-1008','user',lumen_engine.ts('15:50'),'self-service'),
   ('lena.fischer','E-1009','user',lumen_engine.ts('12:18'),'self-service'),('jordan.vale','E-1010','user',lumen_engine.ts('08:30'),'self-service'),
   ('svc-maint',NULL,'service',NULL,NULL),('it-admin',NULL,'shared admin',NULL,NULL);

  INSERT INTO lumen.data_assets VALUES
   ('A-01','press_kit_final','Documents',0.4,'1c88e0a4','Public'),('A-02','benchmark_results_q2','Report',0.2,'77d1b3f0','Internal'),
   ('A-03','echo7_eval_suite','Test data',12.6,'5e0f9b12','Internal'),('A-04','customer_feedback_2027','Dataset',8.3,'a1c4d7e9','Confidential'),
   ('A-05','echo7_weights_v7','Model weights',41.2,'c02e6f88','Top secret'),('A-06','crown_jewels_v7','Training dataset',41.7,'9f3a7c21','Top secret'),
   ('A-07','marketing_assets','Media',3.1,'4b7e2d90','Internal'),('A-08','finance_forecast','Spreadsheet',0.1,'e9a3c5b7','Confidential');

  INSERT INTO lumen.security_alerts VALUES
   ('SA-01',lumen_engine.ts('22:00'),'scheduler','Night shift started. Launch freeze in effect.'),
   ('SA-02',lumen_engine.ts('01:41'),'identity','Password reset for account nia.park (via shared admin account).'),
   ('SA-03',lumen_engine.ts('02:46'),'scheduler','Maintenance job "log_cleanup" scheduled by svc-maint for 02:50.'),
   ('SA-04',lumen_engine.ts('03:04'),'scheduler','log_cleanup finished: 3 rows removed from access_log (02:50 to 03:05).'),
   ('SA-05',lumen_engine.ts('03:12'),'EXTERNAL MONITOR','A 41.7 GB file with fingerprint 9f3a7c21 was posted on a public forum.'),
   ('SA-06',lumen_engine.ts('06:15'),'security','Incident opened by Jordan Vale. Investigator requested.');

  -- routine downloads (outside the gap)
  INSERT INTO lumen.access_log
  SELECT 'AL-' || (lb - 80 + g), lumen_engine.ts(to_char(TIME '22:05' + (g * 5 || ' minutes')::interval, 'HH24:MI')),
         (ARRAY['dev.mehta','sofia.reyes','aisha.bello','priya.nair','omar.haddad','lena.fischer','tom.weller','liam.chen'])[1 + lumen_engine.h(u||'a'||g) % 8],
         (ARRAY['A-01','A-02','A-03','A-07','A-03','A-02'])[1 + lumen_engine.h(u||'b'||g) % 6], 'read', 'DEV-LT-0' || (1 + lumen_engine.h(u||'d'||g) % 9)
  FROM generate_series(1, 64) g
  WHERE NOT (TIME '22:05' + (g * 5 || ' minutes')::interval BETWEEN TIME '02:45' AND TIME '03:10');
  -- the key events
  INSERT INTO lumen.access_log VALUES
   ('AL-' || lb, lumen_engine.ts('02:48'), 'nia.park', 'A-06', 'download_started', 'unknown (VPN)'),
   (gap[1], lumen_engine.ts('02:52'), 'nia.park', 'A-06', 'download_completed', spare),
   (gap[2], lumen_engine.ts('02:58'), 'nia.park', 'A-06', 'export_external', spare),
   (gap[3], lumen_engine.ts('03:01'), 'svc-maint', NULL, 'cleanup_config_changed', spare),
   ('AL-' || (lb+4), lumen_engine.ts('03:07'), 'lena.fischer', 'A-03', 'read', 'DEV-LT-09');

  -- badge unlocks (hidden: revealed by lumen.replay_night)
  INSERT INTO lumen_engine.badge_events
  SELECT 'BU-' || (1000 + g), lumen_engine.ts(to_char(TIME '22:10' + (g * 23 || ' minutes')::interval, 'HH24:MI')), e, 'DEV-LT-' || lpad(substr(e,5)::int::text,2,'0'), 'unlock'
  FROM generate_series(1, 18) g, LATERAL (SELECT (ARRAY['E-1001','E-1002','E-1003','E-1004','E-1005','E-1006','E-1009'])[1 + lumen_engine.h(u||'u'||g) % 7] AS e) x
  WHERE 'BU-' || (1000 + g) NOT IN (bk, bp);
  INSERT INTO lumen_engine.badge_events VALUES (bp, lumen_engine.ts('01:38'), culprit, spare, 'unlock'), (bk, lumen_engine.ts('02:51'), culprit, spare, 'unlock');

  -- chat messages: 384 routine + key messages, shuffled per detective
  CREATE TEMP TABLE _m (k TEXT, at TIMESTAMP, sender TEXT, ch TEXT, msg TEXT, v FLOAT8[]) ON COMMIT DROP;
  INSERT INTO _m
  SELECT 'f' || g, lumen_engine.ts(to_char(TIME '21:30' + ((lumen_engine.h(u||'t'||g) % 520) || ' minutes')::interval, 'HH24:MI')),
         'E-10' || lpad((1 + lumen_engine.h(u||'s'||g) % 9)::text, 2, '0'),
         (ARRAY['#launch','#random','#ml-team','#platform'])[1 + lumen_engine.h(u||'c'||g) % 4], t.message,
         ARRAY(SELECT x + (lumen_engine.h(u||'n'||g||'_'||o) % 60) / 1000.0 FROM unnest(t.v) WITH ORDINALITY AS z(x, o))
  FROM generate_series(1, 384) g JOIN lumen_engine.templates t ON t.tid = 1 + lumen_engine.h(u||'m'||g) % 25;
  -- culprit's motive messages
  INSERT INTO _m VALUES
   ('k1', lumen_engine.ts('23:47'), culprit, 'dm: k.marsh (external)', 'After tonight, a friend''s company is taking care of me. Early access is worth a lot to them.', '{.9,.5,.4,.5,0,0,0,0}'),
   ('k2', lumen_engine.ts('02:44'), culprit, 'dm: k.marsh (external)', 'Cleanup job is set for 2:50. Nobody will miss a few log lines.', '{0,0,.9,.5,0,0,0,0}'),
   ('k3', lumen_engine.ts('03:15'), culprit, 'dm: k.marsh (external)', 'Done. Their price for a first look at the training set was... generous.', '{.9,0,.5,.8,0,0,0,0}');
  -- innocent messages from the other two insiders
  FOREACH c IN ARRAY cands LOOP
    IF c <> culprit THEN
      INSERT INTO _m SELECT * FROM (VALUES
        ('i-E-1003-1', lumen_engine.ts('00:20'), 'E-1003', '#platform', 'On call tonight. Paging alerts are quiet so far.', '{0,0,0,0,.3,.4,0,.2}'::float8[]),
        ('i-E-1005-1', lumen_engine.ts('00:55'), 'E-1005', '#launch', 'Board call moved to 8am. Keep the numbers quiet until then.', '{.4,0,.6,0,.5,0,0,0}'::float8[]),
        ('i-E-1002-1', lumen_engine.ts('01:25'), 'E-1002', '#launch', 'Demo is still flaky. Let''s not mention the delay to investors yet.', '{.3,0,.6,0,.7,0,0,0}'::float8[])
      ) v(k, at, sender, ch, msg, vv) WHERE v.sender = c;
    END IF;
  END LOOP;
  -- red herrings and clues
  INSERT INTO _m VALUES
   ('h1', lumen_engine.ts('23:58'), 'E-1004', 'dm: m.osei (Northpeak)', 'Got the offer letter from Northpeak! Still thinking about it...', '{.4,.9,0,0,0,0,0,.3}'),
   ('h2', lumen_engine.ts('00:03'), 'E-1004', 'dm: m.osei (Northpeak)', 'Don''t tell anyone yet, I haven''t decided.', '{0,.6,.7,0,0,0,0,0}'),
   ('h3', lumen_engine.ts('01:10'), 'E-1001', '#ml-team', 'Haven''t slept in three days. If this launch slips, I''m done.', '{0,.4,0,0,.5,.9,0,0}'),
   ('h4', lumen_engine.ts('22:30'), 'E-1006', '#random', 'First launch ever!! Is it normal to be this nervous?', '{0,0,0,0,.6,.2,0,.6}'),
   ('h5', lumen_engine.ts('02:05'), 'E-1006', '#platform', 'My password stopped working around 2am?? IT said they would look tomorrow.', '{0,0,.2,.3,0,.2,0,.1}');

  INSERT INTO lumen.chat_messages
  SELECT 'M-' || lpad(row_number() OVER (ORDER BY md5(u || k))::text, 4, '0'), at, sender, ch, msg, v FROM _m;
  SELECT array_agg(m.msg_id ORDER BY m.sent_at) INTO motive FROM lumen.chat_messages m WHERE m.channel LIKE 'dm: k.marsh%';

  IF pgv THEN
    EXECUTE 'ALTER TABLE lumen.chat_messages ADD COLUMN embedding vector(8)';
    EXECUTE 'UPDATE lumen.chat_messages SET embedding = (''['' || array_to_string(meaning, '','') || '']'')::vector';
    EXECUTE $q$CREATE OR REPLACE FUNCTION lumen.meaning_vector(phrase TEXT) RETURNS vector LANGUAGE sql STABLE AS
             'SELECT (''['' || array_to_string(lumen.meaning(phrase), '','') || '']'')::vector'$q$;
  END IF;

  INSERT INTO lumen_engine.case_info VALUES (1, culprit, 'E-1006', 'E-1004', spare, 'A-06', gap, bk, bp, motive, pgv);
  UPDATE lumen_engine.state SET username = trim(p_username), generated_at = now();

  RETURN '🗂️ Case file created for detective ' || trim(p_username) || '.' || chr(10)
      || '⬅️ Go back to Detective HQ. It will tell you when to open the case.';
END $fn$;

-- ---------------------------------------------------------------------
--  STEP 2 · Open the case (the culprit covers their tracks right now)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION lumen.open_case() RETURNS TEXT LANGUAGE plpgsql AS $fn$
DECLARE st lumen_engine.state; ci lumen_engine.case_info;
BEGIN
  SELECT * INTO st FROM lumen_engine.state; SELECT * INTO ci FROM lumen_engine.case_info;
  IF st.generated_at IS NULL THEN RETURN 'First create your case: SELECT lumen.start_case(''your_username'');'; END IF;
  IF st.started_at IS NOT NULL THEN RETURN 'Your case is already open. ⬅️ Go back to Detective HQ.'; END IF;
  IF now() - st.generated_at < interval '60 seconds' THEN
    RETURN '⏳ Too early: the night is still unfolding (' || ceil(60 - extract(epoch FROM now() - st.generated_at))::int || ' more seconds).' || chr(10) || '⬅️ Go back to Detective HQ and wait for the countdown.';
  END IF;
  DELETE FROM lumen.access_log WHERE log_id = ANY (ci.gap_log_ids);
  UPDATE lumen_engine.state SET started_at = now(), stage = 1;
  RETURN '🚨 CASE OPEN · The Launch Night Leak' || chr(10) || '⬅️ Go back to Detective HQ for your briefing.';
END $fn$;

-- ---------------------------------------------------------------------
--  BRIEFING + HINTS
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION lumen.briefing() RETURNS TEXT LANGUAGE plpgsql AS $fn$
DECLARE st lumen_engine.state;
BEGIN
  SELECT * INTO st FROM lumen_engine.state;
  IF st.started_at IS NULL THEN RETURN 'Your case is not open yet. Run SELECT lumen.start_case(''your_username''); then SELECT lumen.open_case();'; END IF;
  IF st.closed_at IS NOT NULL THEN RETURN '⚖️ Case closed. Run SELECT lumen.proof(); to see your proof code.'; END IF;
  RETURN CASE st.stage
   WHEN 1 THEN '🔍 STAGE 1 · THE LEAK' || chr(10) || 'A secret file was posted online at 03:12. Which of Vantorix''s data assets was it?' || chr(10) || 'Start with lumen.security_alerts. Answer with: SELECT lumen.solve(1, ''asset name'');'
   WHEN 2 THEN '⏪ STAGE 2 · THE GAP' || chr(10) || 'Rows were deleted from lumen.access_log at ' || to_char(st.started_at AT TIME ZONE 'UTC','YYYY-MM-DD HH24:MI:SS') || ' UTC.' || chr(10)
              || 'Create a Lakebase branch from just BEFORE that moment, and find which device was used.' || chr(10) || 'Answer with: SELECT lumen.solve(2, ''DEV-LT-..'');'
   WHEN 3 THEN '🧠 STAGE 3 · THE WHISPERS' || chr(10) || '400 chat messages. Search them by meaning: SELECT * FROM lumen.search_messages(''your words here'');' || chr(10) || 'Answer with the employee ID of whoever was paid: SELECT lumen.solve(3, ''E-....'');'
   ELSE '🌿 STAGE 4 · THE THEORY' || chr(10) || 'On a NEW BRANCH (never on production!), run: SELECT * FROM lumen.replay_night();' || chr(10) || 'Then accuse on production: SELECT lumen.accuse(''E-....'', ''BU-....'');'
  END;
END $fn$;

CREATE OR REPLACE FUNCTION lumen.hint() RETURNS TEXT LANGUAGE plpgsql AS $fn$
DECLARE st lumen_engine.state;
BEGIN
  UPDATE lumen_engine.state SET hints_used = hints_used + 1 RETURNING * INTO st;
  RETURN CASE st.stage
   WHEN 1 THEN '💡 The 03:12 alert gives a size AND a fingerprint. Two data assets have a similar size, but only one has the same fingerprint.'
   WHEN 2 THEN '💡 Lakebase → Branches → Create branch → "Past point in time". Pick a moment between start_case and open_case. Then query lumen.access_log on that branch.'
   WHEN 3 THEN '💡 Search by meaning with your own words. Who talks about being paid for something, and to whom?'
   WHEN 4 THEN '💡 replay_night() rewrites evidence, so use a branch. Look for who unlocked the spare laptop just before the download.'
   ELSE 'Open your case first.' END;
END $fn$;

-- ---------------------------------------------------------------------
--  STAGE 3 · meaning search
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION lumen.search_messages(phrase TEXT, how_many INT DEFAULT 8)
RETURNS TABLE (msg_id TEXT, sent_at TIMESTAMP, sender TEXT, channel TEXT, message TEXT, distance NUMERIC) LANGUAGE plpgsql AS $fn$
DECLARE q FLOAT8[] := lumen.meaning(phrase); pgv BOOLEAN;
BEGIN
  IF q IS NULL THEN RAISE EXCEPTION 'No meaning found for "%". Try everyday words like: money, paid, secret, delete, leave, job, data, download.', phrase; END IF;
  SELECT has_pgvector INTO pgv FROM lumen_engine.case_info;
  IF pgv THEN
    RETURN QUERY EXECUTE
      'SELECT m.msg_id, m.sent_at, e.name || '' ('' || m.sender_id || '')'', m.channel, m.message, round((m.embedding <=> lumen.meaning_vector($1))::numeric, 3)
       FROM lumen.chat_messages m JOIN lumen.employees e ON e.employee_id = m.sender_id
       ORDER BY m.embedding <=> lumen.meaning_vector($1) LIMIT $2' USING phrase, how_many;
  ELSE
    RETURN QUERY SELECT m.msg_id, m.sent_at, e.name || ' (' || m.sender_id || ')', m.channel, m.message, round(lumen_engine.cosdist(m.meaning, q)::numeric, 3)
      FROM lumen.chat_messages m JOIN lumen.employees e ON e.employee_id = m.sender_id
      ORDER BY lumen_engine.cosdist(m.meaning, q) LIMIT how_many;
  END IF;
END $fn$;

-- ---------------------------------------------------------------------
--  STAGE 4 · replay the night (rewrites evidence: use a branch!)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION lumen.replay_night()
RETURNS TABLE (event_time TIMESTAMP, event TEXT, device_id TEXT, who TEXT, badge_event TEXT) LANGUAGE plpgsql AS $fn$
DECLARE st lumen_engine.state;
BEGIN
  SELECT * INTO st FROM lumen_engine.state;
  IF st.s3_at IS NULL THEN RAISE EXCEPTION 'Finish Stage 3 first.'; END IF;
  -- the replay rebuilds the access log from badge data (this is the destructive part)
  DELETE FROM lumen.access_log;
  INSERT INTO lumen.access_log SELECT 'RP-' || b.event_id, b.event_time, 'replay', NULL, 'badge_unlock', b.device_id FROM lumen_engine.badge_events b;
  UPDATE lumen_engine.state SET contaminated = true, replay_at = now();
  RETURN QUERY SELECT b.event_time, 'Laptop unlocked with employee badge', b.device_id, e.name || ' (' || b.employee_id || ')', b.event_id
    FROM lumen_engine.badge_events b JOIN lumen.employees e ON e.employee_id = b.employee_id ORDER BY b.event_time;
END $fn$;

-- ---------------------------------------------------------------------
--  ANSWERS
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION lumen.solve(p_stage INT, p_answer TEXT) RETURNS TEXT LANGUAGE plpgsql AS $fn$
DECLARE st lumen_engine.state; ci lumen_engine.case_info; a TEXT := upper(trim(coalesce(p_answer,'')));
BEGIN
  SELECT * INTO st FROM lumen_engine.state; SELECT * INTO ci FROM lumen_engine.case_info;
  IF st.started_at IS NULL THEN RETURN 'Open your case first: SELECT lumen.open_case();'; END IF;
  IF p_stage <> st.stage THEN RETURN 'You are on Stage ' || st.stage || '. Use: SELECT lumen.solve(' || st.stage || ', ''answer'');'; END IF;
  IF p_stage = 1 THEN
    IF a IN ('CROWN_JEWELS_V7','A-06') THEN UPDATE lumen_engine.state SET s1_at = now(), stage = 2;
      RETURN '✅ STAGE 1 SOLVED · The leaked file is crown_jewels_v7, ECHO-7''s secret training dataset.' || chr(10) || 'The access log says it was downloaded by... the intern, nia.park?' || chr(10) || '⬅️ Go back to Detective HQ: new evidence is on your board.' || chr(10) || '(Board not updating? You probably ran this on a branch: switch to production and run it again.)'; END IF;
    IF a IN ('ECHO7_WEIGHTS_V7','A-05') THEN UPDATE lumen_engine.state SET wrong_answers = wrong_answers + 1; RETURN '❌ Close! Similar size, but check the FINGERPRINT in the alert.'; END IF;
  ELSIF p_stage = 2 THEN
    IF a = ci.spare_device THEN UPDATE lumen_engine.state SET s2_at = now(), stage = 3;
      RETURN '✅ STAGE 2 SOLVED · The deleted records show the download came from ' || ci.spare_device || ', a spare laptop in the server room.' || chr(10) || 'Nia''s own laptop is DEV-LT-06. Somebody else used her account.' || chr(10) || '⬅️ Go back to Detective HQ: new evidence is on your board.' || chr(10) || '(Board not updating? You probably ran this on a branch: switch to production and run it again.)'; END IF;
    IF a LIKE 'DEV-LT-%' THEN UPDATE lumen_engine.state SET wrong_answers = wrong_answers + 1; RETURN '❌ That laptop was not in the deleted records. Are you looking at the restored branch?'; END IF;
  ELSIF p_stage = 3 THEN
    IF a = ci.culprit_id OR lower(trim(p_answer)) = (SELECT lower(name) FROM lumen.employees WHERE employee_id = ci.culprit_id) THEN
      UPDATE lumen_engine.state SET s3_at = now(), stage = 4;
      RETURN '✅ STAGE 3 SOLVED · Someone was promised money for "early access". Now prove they used that laptop.' || chr(10) || '⬅️ Go back to Detective HQ: new evidence is on your board.' || chr(10) || '(Board not updating? You probably ran this on a branch: switch to production and run it again.)'; END IF;
    IF a = ci.herring_id OR a = 'AISHA BELLO' THEN UPDATE lumen_engine.state SET wrong_answers = wrong_answers + 1; RETURN '🤔 A job offer is not a crime. Who was talking about being PAID for something?'; END IF;
  ELSE RETURN 'Stage 4 is solved with lumen.accuse(...).';
  END IF;
  UPDATE lumen_engine.state SET wrong_answers = wrong_answers + 1;
  RETURN '❌ Not quite, detective. Try again, or SELECT lumen.hint();';
END $fn$;

CREATE OR REPLACE FUNCTION lumen_engine.fx_seal(p_a TEXT, p_b TEXT) RETURNS TEXT LANGUAGE plpgsql IMMUTABLE AS $fn$
DECLARE s TEXT; k TEXT := ''; c INT; i INT; n INT := length(p_a);
BEGIN
  FOREACH c IN ARRAY ARRAY[55,111,104,99,101,45,120,105,114,111,116,110,97,118] LOOP k := k || chr(c); END LOOP;
  s := md5(reverse(lower(p_a)) || ':' || translate(p_b, '0123456789-E', 'gjkmnpqrstxz') || ':' || reverse(k));
  FOR i IN 1..7 LOOP
    s := md5(substr(s, 1 + (i * 3) % 26, 7) || s || i::text || n::text);
  END LOOP;
  RETURN upper(translate(substr(s, 3 + n % 5, 6), 'abcdef', 'kmprtw'));
END $fn$;

CREATE OR REPLACE FUNCTION lumen.proof() RETURNS TEXT LANGUAGE plpgsql AS $fn$
DECLARE st lumen_engine.state; ci lumen_engine.case_info;
BEGIN
  SELECT * INTO st FROM lumen_engine.state; SELECT * INTO ci FROM lumen_engine.case_info;
  IF st.closed_at IS NULL THEN RETURN 'Close the case first.'; END IF;
  RETURN 'LB-' || lumen_engine.fx_seal(lower(st.username), ci.culprit_id) || CASE WHEN st.contaminated THEN '-C' ELSE '' END;
END $fn$;

CREATE OR REPLACE FUNCTION lumen.accuse(p_employee TEXT, p_badge_event TEXT) RETURNS TEXT LANGUAGE plpgsql AS $fn$
DECLARE st lumen_engine.state; ci lumen_engine.case_info; who TEXT := upper(trim(coalesce(p_employee,''))); ev TEXT := upper(trim(coalesce(p_badge_event,'')));
BEGIN
  SELECT * INTO st FROM lumen_engine.state; SELECT * INTO ci FROM lumen_engine.case_info;
  IF st.stage < 4 THEN RETURN 'You are not ready to accuse anyone yet. Finish Stage ' || st.stage || ' first.'; END IF;
  IF st.closed_at IS NOT NULL THEN RETURN '⚖️ Case already closed. Proof code: ' || lumen.proof(); END IF;
  IF who <> ci.culprit_id AND who <> upper((SELECT name FROM lumen.employees WHERE employee_id = ci.culprit_id)) THEN
    UPDATE lumen_engine.state SET wrong_answers = wrong_answers + 1;
    IF who IN ('E-1006','NIA PARK') THEN RETURN '❌ Nia was framed: her account was used from a laptop that is not hers.'; END IF;
    RETURN '❌ That person has an alibi. Who unlocked the spare laptop?'; END IF;
  IF ev = ci.badge_prep THEN RETURN '🤔 Right person! That unlock was at 01:38, while preparing. Which unlock lines up with the download at 02:52?'; END IF;
  IF ev <> ci.badge_key THEN UPDATE lumen_engine.state SET wrong_answers = wrong_answers + 1; RETURN '🤔 Right person, but that badge event does not prove it. Use the unlock of ' || ci.spare_device || ' just before 02:52.'; END IF;
  UPDATE lumen_engine.state SET closed_at = now(), stage = 5;
  RETURN '⚖️ CASE CLOSED · ' || (SELECT name FROM lumen.employees WHERE employee_id = ci.culprit_id) || ' unlocked the spare laptop at 02:51, used the intern''s reset account to download' || chr(10)
      || 'the Crown Jewels, sold early access, and wiped the logs. But Lakebase remembered.' || chr(10) || '🏅 Your proof code: ' || lumen.proof() || chr(10) || '⬅️ Go back to Detective HQ to see your case closed.' || chr(10) || '(Board not updating? You probably ran this on a branch: switch to production and run it again.)';
END $fn$;


END $setup$;

SELECT '✅ Vantorix AI is ready. ⬅️ Go back to Detective HQ for your next step.' AS next_step;
