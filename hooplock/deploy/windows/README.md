# HoopLock server on a Windows PC

The shop's Windows 10/11 PC runs the HoopLock server. Customer phones and the shop app reach it at a
fixed https address given by Tailscale Funnel (free; no domain, router or port settings needed).

## Install (about 15 minutes, once)

1. Plug the PC into power and the internet.
2. **Start** → type `PowerShell` → right-click **Windows PowerShell** → **Run as administrator**.
3. Paste and press Enter:

```powershell
irm https://raw.githubusercontent.com/pallavsharmaofficial/brandhoop/claude/keen-ptolemy-7q2r65/hooplock/deploy/windows/install.ps1 | iex
```

4. It asks for **your mobile number** (the admin login).
5. When a browser opens, **sign in to Tailscale** (free account, Google sign-in is fine).
6. If it shows a link about **Funnel**, open it, allow Funnel/HTTPS for this PC, go back, press Enter.
7. At the end it prints, and saves to **C:\HoopLock\HOOPLOCK-SERVER.txt** and a file on the desktop:
   the **server address** (`https://<pc-name>.<something>.ts.net`), admin login and password.

Then open the shop app https://pallavsharmaofficial.github.io/hooplock/app/ → **Connect to real
server** → paste the server address → sign in → create the shop and add keys.

## What it sets up

| Part | Where |
|---|---|
| Server | `C:\HoopLock\app\hooplock\server`, started by the task **HoopLock Server** at every boot (before login), restarts itself if it stops |
| Database | PostgreSQL service, database `hooplock` |
| Public address | Tailscale Funnel → `localhost:8080` (Tailscale runs as a Windows service) |
| Locker app download | served by the server at `<address>/agent/hooplock-agent.apk` |
| Backups | **HoopLock Backup** task daily 02:30 → `C:\HoopLock\backups`, last 30 kept |
| Logs | `C:\HoopLock\logs\server.log` |
| Secrets | `C:\HoopLock\secrets.json` (administrators only) |
| Power | Sleep/hibernate off on mains power; laptop lid close does nothing |

## Everyday commands (PowerShell as administrator)

```powershell
powershell -ExecutionPolicy Bypass -File C:\HoopLock\app\hooplock\deploy\windows\status.ps1
```

```powershell
powershell -ExecutionPolicy Bypass -File C:\HoopLock\app\hooplock\deploy\windows\update.ps1
```

Set up a customer phone (cable or Wi-Fi debugging; while QR setup is not working):

```powershell
powershell -ExecutionPolicy Bypass -File C:\HoopLock\app\hooplock\deploy\windows\setup-phone.ps1 SETUP-CODE
```

Firebase / Razorpay / SMS settings later: add `NAME=value` lines to `C:\HoopLock\extra.env`
(see `hooplock/docs/SETUP.md`), then run `update.ps1`.

## Keep in mind

- The PC must stay **on and online**. If it is off, phones keep their last state and the offline
  8-digit unlock code still works, but new locks/unlocks wait until it is back. A phone that cannot
  reach the server for many days while an EMI is due restricts itself.
- Windows Update restarts are fine: everything starts again by itself. Set **Active hours** to shop
  hours so restarts happen at night.
- Copy `C:\HoopLock\backups` to a pen drive or Google Drive every week.
- Moving to another PC later: install there with the same Tailscale account and restore the latest
  backup (`pg_restore`). Keep the same PC name in Tailscale so the address stays the same, because
  phones remember the address they were set up with.
