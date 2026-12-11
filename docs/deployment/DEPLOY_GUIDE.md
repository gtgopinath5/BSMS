# Deploy guide — Supabase + Render + Vercel

Takes about 30 minutes, all in the browser. Do the steps **in this order**: each
one needs a URL or value from the step before it.

```
 Browser ──▶ Vercel  (frontend/)          static app, BW_API_BASE → Render
              │
              ▼  HTTPS + WebSocket
            Render  (backend/, render.yaml) FastAPI API + customer pages
              │
              ▼  Postgres (session pooler)
            Supabase (database/supabase/schema.sql)

 Shop PC ──▶ edge/ai_barricade_service  ──HTTPS──▶ Render   (optional, on-site)
```

| You will collect | From | Used in |
|---|---|---|
| Supabase **session pooler** connection string | Step 1 | Step 2 |
| Render backend URL, e.g. `https://baywatch-api.onrender.com` | Step 2 | Steps 3, 4, 6 |
| Login passwords (master / admin / worker) | Step 2 | Step 5 |
| Vercel frontend URL, e.g. `https://bsms-frontend.vercel.app` | Step 3 | Step 4 |

---

## Step 1 — Database on Supabase

1. [supabase.com](https://supabase.com) → **New project**.
   - Region: **Southeast Asia (Singapore)** — the same region as the Render service.
   - Database password: generate one and **save it** (you need it in step 1.5).
2. Wait until the project is ready, then open **SQL Editor → New query**.
3. Open [`database/supabase/schema.sql`](../../database/supabase/schema.sql) from this
   repo, copy **all** of it, paste, and press **Run**. It should finish with
   "Success. No rows returned".
   - It creates every table, index and constraint the backend uses.
   - It turns on **Row Level Security** on every table and removes access for
     Supabase's public `anon` / `authenticated` roles. The backend connects as the
     database owner, which is unaffected. Without this, anyone with your project's
     public API key could read the `users` table.
   - It contains **no data**: branches, bays and logins are created by the backend
     on its first start (step 2).
4. Check: **Table Editor** lists the tables, each marked "RLS enabled".
5. Click **Connect** (top bar) → **Session pooler**. Copy the URI. It looks like:
   ```
   postgresql://postgres.abcdefghijkl:[YOUR-PASSWORD]@aws-0-ap-southeast-1.pooler.supabase.com:5432/postgres
   ```
   - Replace `[YOUR-PASSWORD]` with the password from 1.1 and add `?sslmode=require`
     to the end.
   - If the password contains `@ : / ? # %`, URL-encode them (`@` → `%40`, `#` → `%23`…)
     or regenerate a password without them.
   - Use **Session pooler** (port **5432**, user `postgres.<ref>`). Not "Direct
     connection" (IPv6-only — Render cannot reach it) and not "Transaction pooler"
     (port 6543 — breaks the driver's prepared statements).

## Step 1b — Moving your existing data (optional)

Skip this for a fresh start. To bring over your local data (jobs, sessions,
approvals, intake, parts catalog, users…):

**Where it is:** not a file — your local PostgreSQL 17 server on port **5433**,
database **`bsms`** (the `DATABASE_URL` in `backend/.env`). The `baywatch.db` /
`x.db` files in the repo are empty leftovers.

**The export** is `backups/supabase_data_<date>.sql` (git-ignored — it holds
customer data and password hashes; never commit or share it). It was made from
a *copy* of your database, with two adjustments; your local database itself is
unchanged:
- 4 empty cells in columns that a fresh schema marks required were filled with
  the app's defaults (`false` / `0`).
- 6 users still had the public default passwords from `seed.py`, so they got new
  ones, listed in `backups/SUPABASE_LOGINS_<date>.txt`. User `1234` is unchanged.

**Load it** — after step 1.3 (`schema.sql`), from a terminal in the repo folder.
The SQL Editor can't take a 2 MB data file; use `psql` (already installed):

```bash
cd ~/bsms
psql "postgresql://postgres.YOUR_REF:YOUR_PASSWORD@aws-0-YOUR-REGION.pooler.supabase.com:5432/postgres?sslmode=require" \
  --single-transaction -v ON_ERROR_STOP=1 \
  -c 'SET session_replication_role = replica' \
  -f backups/supabase_data_2026-12-11.sql
```

(the same session-pooler string as step 1.5). It runs in one transaction: it
either loads everything or nothing. Check in **Table Editor** that e.g.
`parts_master` has 5492 rows.

Then:
- In step 2 the backend sees existing users and **does not seed** — log in with the
  passwords from `backups/SUPABASE_LOGINS_<date>.txt`, not the `SEED_*` values.
- Recordings and intake photos are files in `backend/media/`, not in the
  database. They are not moved (the free Render plan has no disk); the app shows
  them as unavailable rather than broken.
- Sessions that were paused when you exported have no live timer in the cloud —
  an admin re-starts those bays.
- Kept using the app locally after exporting? Make a fresh export right before
  you go live, or the newest local work is missing.

## Step 2 — Backend on Render

1. [render.com](https://render.com) → sign in with GitHub → **New → Blueprint**.
2. Pick the repo **gtgopinath5/BSMS**, branch `main`. Render reads
   [`render.yaml`](../../render.yaml) and shows one web service, **baywatch-api**.
3. It asks for the values marked `sync: false`:

   | Key | Value now |
   |---|---|
   | `DATABASE_URL` | the session-pooler string from step 1.5 |
   | `CORS_ORIGINS` | leave **empty** (set in step 4) |
   | `CUSTOMER_WATCH_BASE_URL` | leave **empty** (set in step 4) |

4. **Apply**. The first build takes ~10 minutes (system packages + Python deps).
5. When it is live, copy the URL at the top of the service page
   (e.g. `https://baywatch-api.onrender.com` — the name may get a suffix).
6. Check it: open `https://<render-url>/ready` → `{"success":true,"data":{"ready":true,…}}`.
7. **Environment** tab → reveal and save `SEED_MASTER_PASSWORD`,
   `SEED_ADMIN_PASSWORD`, `SEED_WORKER_PASSWORD`. These are the login passwords for
   the users `master`, `admin` and `worker` (also `emp-815`, `emp-790`, `emp-808`).
   Render generated them; the repo's code defaults are **not** used.
   (Did step 1b? Then seeding was skipped: use the passwords in
   `backups/SUPABASE_LOGINS_<date>.txt` instead.)

## Step 3 — Frontend on Vercel

1. [vercel.com](https://vercel.com) → **Add New… → Project** → import **gtgopinath5/BSMS**.
   (Already have the `bsms-frontend` project? Use it: **Settings → General**.)
2. **Root Directory: `frontend`** ← the important one. Framework preset: **Other**.
   Leave build/output settings alone — [`frontend/vercel.json`](../../frontend/vercel.json) sets them.
3. **Environment Variables** → add
   `BW_API_BASE` = your Render URL from step 2.5 (https, no trailing slash).
4. **Deploy** (existing project: **Deployments → ⋯ → Redeploy**).
   The build fails on purpose if `BW_API_BASE` is missing.
5. Copy the production URL (e.g. `https://bsms-frontend.vercel.app`).

## Step 4 — Connect them and switch to production mode (Render)

Render → **baywatch-api → Environment** → edit:

| Key | Value |
|---|---|
| `CORS_ORIGINS` | your Vercel URL from step 3.5 (several: comma-separated) |
| `CUSTOMER_WATCH_BASE_URL` | your **Render** URL from step 2.5 (customer links are served by the backend) |
| `SEED_ON_STARTUP` | `false` |
| `APP_ENV` | `production` |

**Save, rebuild and deploy.** In production mode the backend refuses to start if
any security setting is wrong, and the **Logs** tab names it (`config: ✗ …`).
If it comes up and `/ready` answers, the configuration is right.

## Step 5 — Test the live site

1. Open the Vercel URL → pick **Chennai** → log in as `master` with the password from step 2.7.
2. Also try `admin` and `worker`.
3. On the free Render plan the first visit after ~15 minutes idle shows
   "Loading facilities…" for up to a minute while the backend wakes up.

## Step 6 (optional) — On-site parts (`edge/`)

These run at the service centre, not in the cloud:

- **AI barricade service** ([`edge/ai_barricade_service`](../../edge/ai_barricade_service/README.md))
  needs the RTSP cameras on the local network and more CPU than a free cloud
  instance. On the shop PC: copy `.env.example` to `.env`, set
  `BSMS_BACKEND_URL=https://<render-url>/api/v1` and `BARRICADE_INTERNAL_TOKEN` =
  the `BARRICADE_INGEST_TOKEN` value from Render's Environment tab, then start it
  (commands in its README). The admin AI panel talks to it at
  `http://localhost:8811`, so use that panel **from the same PC** — browsers block
  an https site from calling plain-http addresses on the LAN.
- **ESP32 bay timers** ([`edge/esp32_bay_timer`](../../edge/esp32_bay_timer/README.md))
  need an MQTT broker that both the devices and Render can reach (a hosted
  broker). Until then keep `MQTT_ENABLED=false`; the on-screen timers still work.

---

## Updating later

Push to `main`. Render redeploys when anything under `backend/` changes; Vercel
redeploys the frontend. Database changes are applied by the backend itself on
start (it only ever **adds** tables/columns). New tables get RLS automatically
(the trigger installed by `schema.sql`).

## Free-plan limits

| Service | Limit | Fix |
|---|---|---|
| Render | Sleeps after 15 min idle (~1 min wake-up) | Starter plan |
| Render | No persistent disk: recordings / intake photos lost on redeploy | Starter + disk at `/code/media`, or Google Drive archival |
| Render | No Redis: a running bay countdown is lost if the server restarts | Add a Render Key Value instance, set `REDIS_URL` |
| Supabase | Project pauses after a week with no activity | Open the site regularly, or Pro plan |

## Troubleshooting

| Symptom | Cause / fix |
|---|---|
| Vercel build: "BW_API_BASE is missing" | Step 3.3 not done, or not set for **Production** |
| Vercel build can't find `package.json` | Root Directory is not `frontend` (step 3.2) |
| Login page: facilities never load / "Failed to fetch" | `CORS_ORIGINS` on Render ≠ the exact Vercel URL (https, no slash), or Render is still waking up |
| Works on the main Vercel URL, not on preview URLs | Expected: only origins in `CORS_ORIGINS` are allowed |
| Render deploy fails: `config: ✗ …` in logs | Production check named a setting — fix that key (step 4) |
| Render logs: `Network is unreachable` / IPv6 address | `DATABASE_URL` uses the direct host — use the **Session pooler** string |
| Render logs: `prepared statement … does not exist` | `DATABASE_URL` uses port 6543 — use port **5432** (session pooler) |
| Render logs: `password authentication failed` | Wrong password, or special characters not URL-encoded |
| Render logs: `Max client connections reached` | Lower `DB_POOL_SIZE` / `DB_MAX_OVERFLOW` |
| Customer watch / approval links open `localhost` | `CUSTOMER_WATCH_BASE_URL` not set to the Render URL |
| "Invalid username or password" with the seeded users | Use the Render-generated passwords (step 2.7), not the code defaults |
