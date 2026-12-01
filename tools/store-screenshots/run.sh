#!/usr/bin/env bash
# Shows the looks for the store screenshots in the Connect IQ simulator, one after another.
#
# It builds a throwaway copy of the face (its own app id and key, so the real face's settings are
# untouched) with ScreenshotHarnessApp.mc as the entry. The copy shows 10:09:22, 78% battery,
# 6,234 steps and 62 bpm, and the harness switches the look every 40 s, printing
# "SHOT <n> <name>" as each is ready to capture with File > Save Screen Capture.
#
# Usage: tools/store-screenshots/run.sh [--pro] [device]    (default fenix847mm; about 4 minutes)
#   --pro  Pro's looks instead (ProScreenshotHarnessApp.mc: the Flashlight, about 7 minutes for 10);
#          ONLY=<n> shows just shot n, e.g. ONLY=10 tools/store-screenshots/run.sh --pro venux1
#
# The simulator must be open and free. The build is named Screenshots.prg, not
# MinimalismFace.prg, so the simulator keeps the real face's name and settings apart.
# BUILD_ONLY=1 only checks that it builds.
set -u
cd "$(dirname "$0")/../.."
REPO="$PWD"
HERE="$REPO/tools/store-screenshots"
WORK="${TMPDIR:-/tmp}/minimalism-screenshots"
WORK="${WORK%/}"
PRO=""
if [ "${1:-}" = "--pro" ]; then
  PRO=1
  shift
fi
DEVICE="${1:-fenix847mm}"
CIQ_DIR="$HOME/Library/Application Support/Garmin/ConnectIQ"
SDK="${CONNECTIQ_SDK:-$(head -n 1 "$CIQ_DIR/current-sdk.cfg")}"
SDK="${SDK%/}"

die() {
  echo "error: $*" >&2
  exit 1
}

case "$WORK" in *" "*) die "the work folder's path has a space, which breaks the build: $WORK" ;; esac
[ -x "$SDK/bin/monkeyc" ] || die "Connect IQ SDK not found at $SDK"
[ -n "${BUILD_ONLY:-}" ] || pgrep -f "ConnectIQ.app/Contents/MacOS/simulator" >/dev/null || die "open the Connect IQ simulator first"

mkdir -p "$WORK"
cd "$WORK" || die "can't use $WORK"
if [ ! -f key.der ]; then
  openssl genrsa -out key.pem 4096 2>/dev/null
  openssl pkcs8 -topk8 -inform PEM -outform DER -in key.pem -out key.der -nocrypt
fi
if [ -n "$PRO" ]; then
  # Pro's manifest under its own throwaway id, and Pro's jungle with source-pro/ as pro/
  sed -e 's/id="698b08d6-cd35-471f-882c-a1f1dd522b5c"/id="7d2c4e91-3b5a-4f08-9c6e-1a2b3c4d5e70"/' \
      -e 's/entry="MinimalismFaceApp"/entry="ScreenshotHarnessApp"/' "$REPO/manifest-pro.xml" > manifest.xml
  sed -e '/^base.sourcePath/d' -e 's/^project.manifest.*/project.manifest = manifest.xml/' \
      "$REPO/pro.jungle" "$REPO/common.jungle" > monkey.jungle
  printf 'base.sourcePath = app;pro;driver\n' >> monkey.jungle
else
  sed -e 's/id="db7870cd-efb3-40fd-a206-95fdb309e335"/id="7d2c4e91-3b5a-4f08-9c6e-1a2b3c4d5e6f"/' \
      -e 's/entry="MinimalismFaceApp"/entry="ScreenshotHarnessApp"/' "$REPO/manifest.xml" > manifest.xml
  # Lite's jungle and the shared watch settings in one file, compiling app/ and driver/
  sed -e '/^base.sourcePath/d' "$REPO/monkey.jungle" "$REPO/common.jungle" > monkey.jungle
  printf 'base.sourcePath = app;driver\n' >> monkey.jungle
fi
for folder in "$REPO"/resources "$REPO"/resources-* "$REPO"/personality "$REPO/source" "$REPO/source-pro"; do
  rsync -a --delete "$folder/" "$WORK/$(basename "$folder")/"
done
rm -rf app pro driver
mv source app
[ -n "$PRO" ] && mv source-pro pro
mkdir driver
rm app/MinimalismFaceApp.mc
if [ -n "$PRO" ]; then
  sed -e "s/^const ONLY = 0;/const ONLY = ${ONLY:-0};/" "$HERE/ProScreenshotHarnessApp.mc" > driver/ScreenshotHarnessApp.mc
else
  cp "$HERE/ScreenshotHarnessApp.mc" driver/
fi
# Fixed time and readings, so every capture looks the same
sed -i '' -e 's/System\.getClockTime()/harnessClockTime()/' \
  -e 's/ActivityMonitor\.getInfo()\.steps/6234/' \
  -e 's/var heartRate = readHeartRate();/var heartRate = 62;/' \
  -e 's/System\.getSystemStats()\.battery/78.0/' app/MinimalismFaceView.mc

rm -f Screenshots.prg
"$SDK/bin/monkeyc" -f monkey.jungle -y key.der -d "$DEVICE" -o Screenshots.prg -w 2>&1 | grep -E 'ERROR|WARNING|BUILD' | sed "s|$WORK/||"
[ -f Screenshots.prg ] || die "the screenshot app didn't build"
[ -n "${BUILD_ONLY:-}" ] && exit 0

: > run.log
"$SDK/bin/monkeydo" Screenshots.prg "$DEVICE" > run.log 2>&1 &
RUN_PID=$!
disown
seen=0
for _ in $(seq 900); do
  grep -E "Error:|Exception" run.log && break
  now=$(grep -c "^SHOT " run.log)
  if [ "$now" -gt "$seen" ]; then
    grep "^SHOT " run.log | tail -n +"$((seen + 1))"
    seen=$now
  fi
  grep -q "SHOTS DONE" run.log && break
  sleep 1
done
sleep 2
kill "$RUN_PID" 2>/dev/null
pkill -f "MonkeyDoDeu[x] -f Screenshots.prg" 2>/dev/null
echo "done; log: $WORK/run.log"
