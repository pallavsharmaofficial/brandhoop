#!/usr/bin/env bash
# Sets up one customer phone with HoopLock over USB (or Wi-Fi) debugging, in one command.
# Use this while QR setup is not working.
#
# Before running, on the phone:
#   1. Factory reset. During setup SKIP Wi-Fi (so no Google / Samsung account is added).
#   2. Settings > About phone > Software information > tap "Build number" 7 times.
#   3. Settings > Developer options > USB debugging ON. Plug in the cable, tap "Allow".
#      (Wi-Fi instead: adb pair <ip:port> <code> && adb connect <ip:port> first.)
#   4. In the shop app: customer > Enrollment QR > Make a new QR > copy "Setup code (USB setup)".
#
# Run:   bash hooplock/tools/setup-phone.sh <setup-code> [server-url]
# After: the agreement screen opens on the phone. Customer taps "I agree" (tap OK if a
#        "call redirection" message appears). Debugging is switched off by HoopLock itself.
set -euo pipefail

CODE="${1:-}"
SERVER="${2:-${HOOPLOCK_SERVER:-}}"
HERE="$(cd "$(dirname "$0")" && pwd)"
APK="$HERE/../agent-dist/hooplock-agent.apk"

if [ -z "$CODE" ] || [ -z "$SERVER" ]; then
  echo "Usage: bash $0 <setup-code> <server-url>   (or set HOOPLOCK_SERVER once)"; exit 1
fi
command -v adb >/dev/null || { echo "adb not found. Install Android platform-tools."; exit 1; }

n=$(adb devices | awk 'NR>1 && $2=="device"' | wc -l | tr -d ' ')
[ "$n" = "1" ] || { echo "Need exactly one phone connected (found $n). Check the cable / 'Allow' prompt."; adb devices; exit 1; }

accounts=$(adb shell dumpsys account | awk '/Accounts:/{print $2; exit}')
if [ "${accounts:-0}" != "0" ]; then
  echo "This phone has $accounts account(s) (Google/Samsung). Remove them or factory reset, then retry."; exit 1
fi

echo "1/4 Checking server..."
curl -fsS --max-time 15 "$SERVER/healthz" >/dev/null || { echo "Server $SERVER is not reachable."; exit 1; }

echo "2/4 Installing HoopLock..."
adb install -r "$APK"

echo "3/4 Making HoopLock the device owner..."
adb shell dpm set-device-owner in.hooplock.agent/.admin.HoopAdminReceiver

echo "4/4 Connecting the phone to the shop..."
adb shell am start -n in.hooplock.agent/.ui.UsbSetup --es server "$SERVER" --es token "$CODE"

echo
echo "Done. On the phone: customer taps 'I agree'. In the shop app the customer turns Active."
