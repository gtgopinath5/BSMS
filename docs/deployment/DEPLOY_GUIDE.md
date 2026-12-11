# Deploy guide — Supabase + Render (backend) + Vercel (frontend)

About 30 minutes, all in the browser plus one terminal command if you move your
existing data. Do the steps **in this order** — each needs a URL from the one before.

```
 Browser ──▶ Vercel        (frontend/)          static app, BW_API_BASE → Render
              │  HTTPS + WebSocket
              ▼
            Render         (backend/, render.yaml)  baywatch-api + customer pages
              │  Postgres — Supabase session pooler
              ▼
            Supabase       (database/supabase/schema.sql)

 Shop PC ──▶ edge/ai_barricade_service ──HTTPS──▶ Render   (optional, on-site)
```

| You collect | In step | Used in |
|---|---|---|
| Supabase **Session pooler** URI | 1 | 2 |
| Render backend URL, e.g. `https://baywatch-api.onrender.com` | 2 | 3 |
| Vercel frontend URL, e.g. `https://bsms-frontend.vercel.app` | 3 | 4 |

The backend can't run on Vercel: it needs one always-running process (bay timers
in memory, background scheduler and expiry loops, FFmpeg recording, system
libraries for PDF/OCR). Vercel functions pause between requests and run in
several copies. The frontend is a plain static site, which Vercel serves well.

---

## Step 1 — Database on Supabase

1. Supabase project → region **Southeast Asia (Singapore)** if you are creating it now
   (same region as Render). Keep the **database password** you set.
2. **SQL Editor → New query** → paste all of
   [`database/supabase/schema.sql`](../../database/supabase/schema.sql) → **Run**.
   It should end with "Success. No rows returned".
   - Creates all 38 tables (no data), turns on **Row Level Security** on every
     table and removes access for Supabase's public `anon` / `authenticated` roles.
     The backend connects as the table owner and is unaffected.
   - A notice "Could not install the RLS event trigger…" is fine.
   - Run it **once**. A second run stops with "already exists" and changes nothing.
3. **Table Editor**: 38 tables, each "RLS enabled".
4. **Connect** (top bar) → **Session pooler** → copy the URI:
   ```
   postgresql://postgres.<project-ref>:[YOUR-PASSWORD]@aws-…pooler.supabase.com:5432/postgres
   ```
   Put in your database password, add `?sslmode=require` at the end.
   - Password contains `@ : / ? # %`? URL-encode them (`@` → `%40`) or reset the
     password (**Project Settings → Database**) to one without them.
   - Must be **Session pooler** (port **5432**, user `postgres.<ref>`). "Direct
     connection" is IPv6-only (Render can't reach it); "Transaction pooler" (6543)
     breaks the driver's prepared statements.
   - The API keys (`sb_publishable_…`, `sb_secret_…`) are **not** used by this app.
     Never paste the secret key anywhere; if it was shared, delete it in
     **Project Settings → API Keys**.

## Step 1b — Move your existing data (optional)

Skip for a fresh start. Your local data is **not a file**: it lives in your local
PostgreSQL 17 server (port **5433**, database **`bsms`** — the `DATABASE_URL` in
`backend/.env`). It was exported to `backups/supabase_data_<date>.sql` (git-ignored:
customer data + password hashes — never commit or share).

The export was made from a *copy* (your local database is unchanged), with two
fixes: 4 empty cells filled with the app's defaults, and new passwords for the 6
users that still had the public defaults from `seed.py` — listed in
`backups/SUPABASE_LOGINS_<date>.txt` (user `1234` is unchanged).

After step 1.2, from a terminal (`psql` is installed; the SQL Editor can't take a
2 MB file):

```bash
cd ~/bsms
psql "<session-pooler-URI-from-1.4>" --single-transaction -v ON_ERROR_STOP=1 \
  -c 'SET session_replication_role = replica' \
  -f backups/supabase_data_2026-12-11.sql
```

One transaction: everything loads or nothing does. Check `parts_master` has 5492
rows. Then:
- Log in later with the passwords in `backups/SUPABASE_LOGINS_<date>.txt` (the
  backend sees existing users and does not seed).
- Recordings / intake photos are files in `backend/media/`, not in the database;
  they are not moved and show as unavailable.
- Sessions paused at export time have no live timer in the cloud — an admin
  re-starts those bays.
- Still using the app locally? Export again right before going live.

## Step 2 — Backend on Render

1. [render.com](https://render.com) → sign in with GitHub → **New → Blueprint**.
2. Repo **gtgopinath5/BSMS**, branch `main`. Render reads [`render.yaml`](../../render.yaml)
   and shows one web service, **baywatch-api**.
3. It asks for two values:

   | Key | Value |
   |---|---|
   | `DATABASE_URL` | the Session pooler URI from step 1.4 |
   | `CORS_ORIGINS` | your Vercel URL if you know it (existing project `bsms-frontend` → `https://bsms-frontend.vercel.app`); otherwise leave **empty** and set it in step 4 |

4. **Apply**. The first build takes ~10 minutes.
5. Copy the URL at the top of the service page, e.g. `https://baywatch-api.onrender.com`
   (Render may add a suffix — use exactly what it shows).
6. Check `https://<render-url>/ready` → `{"success":true,"data":{"ready":true,…}}`.
7. Passwords:
   - **Fresh database:** baywatch-api → **Environment** → reveal
     `SEED_MASTER_PASSWORD`, `SEED_ADMIN_PASSWORD`, `SEED_WORKER_PASSWORD` — for users
     `master`, `admin`, `worker` (workers `emp-815`, `emp-790`, `emp-808` share the
     worker password).
   - **Moved your data (1b):** use `backups/SUPABASE_LOGINS_<date>.txt`.

The backend runs in **production mode from the first boot**. That is safe: it
refuses to start if a seed password is missing or is a code default, and seeding
does nothing once any user exists. Customer watch/approval links automatically
use this service's own URL.

## Step 3 — Frontend on Vercel

1. [vercel.com](https://vercel.com) → your **bsms-frontend** project → **Settings**
   (or **Add New… → Project** → import **gtgopinath5/BSMS** for a new one).
2. **Build and Deployment → Root Directory** → **`frontend`** → Save.
   This is the most important setting. Framework Preset: **Other**; leave the
   build/output/install overrides **off** — [`frontend/vercel.json`](../../frontend/vercel.json) sets them.
3. **Environment Variables** → add `BW_API_BASE` = the Render URL from step 2.5
   (https, no trailing slash) → environment **Production** (also Preview if you like).
4. **Deployments** → latest → **⋯ → Redeploy** (new project: **Deploy**).
   The build fails on purpose if `BW_API_BASE` is missing.
5. Copy the production URL from the project's main page, e.g.
   `https://bsms-frontend.vercel.app`.

## Step 4 — Allow the frontend on the backend (Render)

Skip if you already entered the right Vercel URL in step 2.3.

Render → **baywatch-api → Environment** → `CORS_ORIGINS` = the Vercel URL from
step 3.5 (https, no trailing slash; several: comma-separated) → **Save, rebuild
and deploy**.

## Step 5 — Test the live site

Open the Vercel URL → **Chennai** → log in as `master`, then `admin` and `worker`.
On the free Render plan the backend sleeps after ~15 minutes idle: the page loads
instantly, but "Loading facilities…" can take up to a minute while it wakes up.

## Step 6 (optional) — On-site parts (`edge/`)

- **AI barricade service** ([`edge/ai_barricade_service`](../../edge/ai_barricade_service/README.md)):
  runs on a PC at the service centre (it needs the RTSP cameras on the LAN and more
  CPU than a free cloud instance). Copy `.env.example` to `.env`, set
  `BSMS_BACKEND_URL=https://<baywatch-api host>/api/v1` and
  `BARRICADE_INTERNAL_TOKEN` = baywatch-api's `BARRICADE_INGEST_TOKEN` (Environment
  tab). The admin AI panel talks to it at `http://localhost:8811`, so use that panel
  **from the same PC** (browsers block https pages from calling plain-http LAN
  addresses).
- **ESP32 bay timers** ([`edge/esp32_bay_timer`](../../edge/esp32_bay_timer/README.md)):
  need an MQTT broker both the devices and Render can reach (a hosted broker). Until
  then `MQTT_ENABLED=false`; the on-screen timers work.

---

## Custom domain (later)

Frontend domain: Vercel → **Settings → Domains**, then add it to `CORS_ORIGINS` on
baywatch-api, e.g. `https://app.example.com,https://bsms-frontend.vercel.app`.
API domain: Render → baywatch-api → **Settings → Custom Domains**, then set
`CUSTOMER_WATCH_BASE_URL` to it and update `BW_API_BASE` on Vercel (redeploy).

## Updating

Push to `main`. Render redeploys the backend only when `backend/` changes; Vercel
rebuilds the frontend on every push. The backend applies database changes itself on start
(it only ever **adds** tables/columns); new tables get RLS automatically, or run
[`database/supabase/lock_tables.sql`](../../database/supabase/lock_tables.sql) if
you saw the event-trigger notice in step 1.2.

## Free-plan limits

| Service | Limit | Fix |
|---|---|---|
| baywatch-api | Sleeps after 15 min idle (~1 min wake-up) | Starter plan |
| baywatch-api | No persistent disk: recordings / intake photos lost on redeploy | Starter + disk at `/code/media`, or Google Drive archival |
| baywatch-api | No Redis: a running bay countdown is lost on restart | Render Key Value instance, set `REDIS_URL` |
| Supabase | Project pauses after a week with no activity | Use the site regularly, or Pro plan |

## Troubleshooting

| Symptom | Cause / fix |
|---|---|
| Vercel build: "BW_API_BASE is missing" | Step 3.3 not done, or not set for **Production** — then Redeploy |
| Vercel build can't find `package.json` / wrong output | Root Directory is not `frontend` (step 3.2), or build overrides are on |
| Facilities never load / "Failed to fetch" | Backend still waking up (wait 1 min), or `CORS_ORIGINS` on baywatch-api ≠ the exact Vercel URL (step 4) |
| Works on the main Vercel URL, not on preview URLs | Expected: only origins in `CORS_ORIGINS` are allowed |
| baywatch-api deploy fails, logs show `config: ✗ …` | The production check named a setting — fix that key |
| Logs: `Network is unreachable` / an IPv6 address | `DATABASE_URL` is the direct host — use the **Session pooler** URI |
| Logs: `prepared statement … does not exist` | Port 6543 — use the session pooler on **5432** |
| Logs: `password authentication failed` | Wrong DB password, or special characters not URL-encoded |
| Logs: `Max client connections reached` | Lower `DB_POOL_SIZE` / `DB_MAX_OVERFLOW` |
| "Invalid username or password" | Fresh DB → Render's `SEED_*` values (step 2.7); moved data → `SUPABASE_LOGINS_<date>.txt` |
| Customer watch/approval links point to the wrong host | Custom domain added: set `CUSTOMER_WATCH_BASE_URL` (see Custom domain) |

---

**Alternative:** the frontend can also be a Render Static Site instead of Vercel
(`npm run build:static`, publish `frontend/public`, env `BW_API_BASE`); add its
URL to `CORS_ORIGINS` the same way.
