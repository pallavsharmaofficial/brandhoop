# Go live: from test to selling

Everything here runs on **your personal accounts** (GitHub `pallavsharmaofficial`, a Railway account
made with your personal Gmail, your own domain). Nothing uses a company account.

## What works today (tested 1 Dec 2026, Samsung Galaxy M07, Android 16, app 1.0.5/1.0.6)

| Test | Result |
|---|---|
| Setup over laptop (install, Device Owner, enroll) | Pass |
| Warning screen | Pass |
| Restrict apps (17 apps paused, calls/SMS/settings kept) | Pass |
| Lock screen, kiosk mode, "Call shop" button starts the call | Pass |
| Reboot while locked: still locked | Pass |
| Offline 8-digit unlock code (no internet) | Pass |
| App update while locked keeps the lock | Pass |
| Release: phone freed, HoopLock removable | Pass |
| Blocking calls to other numbers | Not tested (test phone had no SIM) |
| Auto-unlock after EMI payment | Not tested (works only for an *overdue* lock; theft locks stay locked by design) |
| QR setup (6 taps on Welcome screen) | **Still fails** on this Samsung. Use the laptop setup below. |

How fast commands reach a phone: as soon as the customer opens HoopLock or taps "Check again",
otherwise within about 15 minutes (a little longer when the phone is asleep). Add Firebase (step 5)
to get seconds.

## 0. Server on the shop's Windows PC (chosen, no monthly fee)

The server runs on a Windows 10/11 PC with a free fixed https address (Tailscale Funnel). One command
installs everything: see **`hooplock/deploy/windows/README.md`**. Steps 1–3 below (domain, Railway)
are the paid cloud alternative.

## 1. Domain (do this first, ~₹800/year)

Phones remember the server address at setup, forever. Use **your own domain**, never the codespace or
a `*.up.railway.app` address, so you can change hosting later without touching phones.

- Buy e.g. `brandhoop.in` (GoDaddy / Hostinger / Namecheap).
- You will point `api.brandhoop.in` at Railway in step 3.

## 2. Railway account (personal)

1. Sign up at railway.com **with your personal Gmail / GitHub** (`pallavsharmaofficial`).
2. Choose the **Hobby plan** ($5/month, includes $5 of usage).
3. Allow Railway's GitHub app access to the `brandhoop` repository only.

## 3. Deploy

1. New Project → **Deploy from GitHub repo** → `brandhoop`. Then app service → **Settings → Source**:
   branch **`hooplock-live`** (not `main`: `main` publishes the BrandHoop website), and turn on
   **Wait for CI**. `railway.toml` tells Railway to build `hooplock/Dockerfile` and to redeploy only
   when files under `hooplock/` change.
2. In the same project: **+ New → Database → PostgreSQL**.
3. App service → **Variables**:

| Variable | Value |
|---|---|
| `DATABASE_URL` | `${{Postgres.DATABASE_URL}}` |
| `PUBLIC_URL` | `https://api.brandhoop.in` |
| `AGENT_APK_URL` | `https://api.brandhoop.in/agent/hooplock-agent.apk` |
| `AGENT_SIGNATURE_CHECKSUM` | `yX2RBYc2wS6WHuSHBgmIHJNz1J3QSrScV4_Sdu-fRhA` |
| `JWT_SECRET` | output of `openssl rand -hex 32` |
| `ADMIN_PHONE` | your mobile number (shop owner login) |
| `ADMIN_PASSWORD` | a strong password; change it after first login |

4. App service → **Settings → Networking → Custom domain** → `api.brandhoop.in`. Railway shows a
   CNAME record; add it at your domain provider. Wait until Railway shows the certificate as active.
5. Check: `https://api.brandhoop.in/healthz` shows `{"ok":true}`.
6. Open `https://api.brandhoop.in` (the shop app is served there too), log in with ADMIN_PHONE /
   ADMIN_PASSWORD, fill in shop details (name, phone numbers for "Call shop", UPI ID).
7. Backups: in the Postgres service turn on backups if your plan offers them; otherwise take a
   weekly `pg_dump` (Postgres service → Connect gives the command).

## Live releases (how fixes reach the live server)

| Branch | What it is |
|---|---|
| `claude/...` (work branch) | Fixes in progress. Tested on the codespace and test phones. |
| `hooplock-live` | **What admins and customer phones use.** Every push redeploys Railway automatically. |

1. A fix is made and tested on the work branch (codespace + test phone).
2. It is pushed to `hooplock-live`:
   `git push origin <work-branch>:hooplock-live`
3. GitHub runs **HoopLock server checks** (`.github/workflows/hooplock-ci.yml`: typecheck + tests on
   a real PostgreSQL). Only if they pass, Railway builds and swaps in the new version. If the new
   version fails its `/healthz` check, Railway keeps the old one running. No downtime either way.
4. Database changes are applied automatically at start (`hooplock/server/migrations`).
5. A new locker app version (`agent-dist/hooplock-agent.apk`) reaches phones on their next check-in.

Roll back: Railway → app service → Deployments → pick the previous one → **Redeploy**.

## Admin accounts for the BrandHoop team

- `ADMIN_PHONE` / `ADMIN_PASSWORD` is the **super admin** (you). It creates shops (merchants) and
  gives them lock keys.
- Each shop gets an **owner** login. The owner adds **staff** in the shop app (Staff page). Staff can
  sell and enrol phones but cannot change shop settings or staff.
- Every action is recorded in the Audit log with who did it.
- Give every person their own login; never share the super admin password.

## 4. Selling a phone (laptop setup, ~5 minutes per phone)

Needs a laptop with Android platform-tools (`adb`) and this repo.

1. Phone: factory reset. During setup **skip Wi-Fi** (so no Google / Samsung account is added).
   Finish setup, then connect Wi-Fi from Settings.
2. Settings → About phone → Software information → tap **Build number** 7 times →
   Developer options → **USB debugging** on → plug the cable in → tap **Allow**.
3. Shop app: new sale → customer → **Enrollment QR → Make a new QR** → copy **Setup code (USB setup)**.
4. Laptop:

```bash
export HOOPLOCK_SERVER=https://api.brandhoop.in      # once
bash hooplock/tools/setup-phone.sh <setup-code>
```

5. Phone: customer reads the agreement and taps **I agree**. If a "call redirection / IT admin"
   message appears, tap OK (harmless). The customer turns **Active** in the shop app.
6. HoopLock turns debugging off itself. Now the customer can add their Google account.

## 5. Optional, recommended in the first week

| What | Why | Cost |
|---|---|---|
| Firebase project (FCM) | Lock/unlock in seconds instead of minutes | Free |
| Razorpay | Customer pays EMI by link, phone unlocks automatically | ~2% per payment |
| MSG91 + DLT template | SMS reminders | ~₹0.20 per SMS |

Details: `SETUP.md` section 4.

## Monthly cost estimate

| Item | Cost |
|---|---|
| Railway Hobby (app + PostgreSQL, includes $5 usage) | $5 ≈ ₹450 /month, about $5–10 while you have up to a few thousand phones |
| Domain | ~₹800 /year |
| Firebase push | free |
| **Total to start** | **≈ ₹500–600 /month** |

Cheaper alternative: any ₹400–500/month VPS (1 GB RAM) with `deploy/install.sh`. More work to
maintain; Railway is recommended to start.

## Updating the locker app later

The signing key `hooplock-release.jks` (kept outside git, 2 copies) must sign every update.

```bash
cd hooplock/agent-android
# raise versionCode / versionName in app/build.gradle.kts
./gradlew assembleRelease -PdiagUrl=https://api.brandhoop.in   # sale build (adb blocked on phones)
cp app/build/outputs/apk/release/app-release.apk ../agent-dist/hooplock-agent.apk
git commit -am "HoopLock agent x.y.z" && git push   # work branch: test first
git push origin HEAD:hooplock-live                  # then live: Railway redeploys by itself
```

`./gradlew assembleRelease -PhoopTest` makes a **test** build that keeps adb on. Never sell one.

## Testing tomorrow on the codespace

```bash
git pull && (cd hooplock/server && npm run build) && bash hooplock/deploy/codespace/start.sh
```

Codespace stops after 30 minutes without terminal activity (Settings → Codespaces → idle timeout
up to 240 min). Phones enrolled against the codespace address must be released and set up again
after you move to Railway.
