#!/bin/bash
# Puts Apex DuoView on the iPhone plugged into this Mac, in one go:
#   1. finds your signing team (from the Apple ID you signed in to Xcode with),
#   2. saves it, with a bundle ID, in Config/Signing.local.xcconfig (git-ignored, never committed),
#   3. regenerates the Xcode project, builds the app for the phone, installs it and opens it.
#
# Run:  bash ~/apexview-duo/scripts/install-on-duo.sh
#       bash ~/apexview-duo/scripts/install-on-duo.sh --watch   (with the Apple Watch app inside; it  # B8-WCH hook
#       needs Xcode > Settings > Components > watchOS 27, and the watch paired, unlocked and in  # B8-WCH hook
#       Developer Mode; then install it from the Watch app on the phone)  # B8-WCH hook
#       bash ~/apexview-duo/scripts/install-on-duo.sh --shareplay   (with Watch together; needs a  # B8-SP hook
#       paid Apple developer account: a free "Personal Team" can't sign SharePlay)  # B8-SP hook
#
# Done by hand, once, before the first run:
#   - Xcode > Settings… > Accounts: your Apple ID is listed (a free "Personal Team" works).
#   - On the phone: Settings > Privacy & Security > Developer Mode on (the phone restarts).
#   - Phone plugged in with a cable, unlocked, and "Trust" tapped.
#
# It prints no team ID, bundle ID or other personal value, so its output can be shared.
set -euo pipefail

cd "$(dirname "$0")/.."
LOCAL="Config/Signing.local.xcconfig"
OUT="build/device"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

say()  { printf '\n==> %s\n' "$*"; }
fail() { printf '\nStopped: %s\n' "$*" >&2; exit 1; }

command -v xcodegen >/dev/null 2>&1 || fail "XcodeGen isn't installed. Run:  brew install xcodegen  and then this again."
xcrun --find devicectl >/dev/null 2>&1 || fail "Xcode's device tools weren't found. Open Xcode once (let it finish installing), then run this again."
xcrun --find xcodebuild >/dev/null 2>&1 || fail "xcodebuild wasn't found. Open Xcode once, then run this again."
WATCH=false; for a in "$@"; do if [ "$a" = "--watch" ]; then WATCH=true; fi; done  # B8-WCH hook
SHAREPLAY=NO; for a in "$@"; do if [ "$a" = "--shareplay" ]; then SHAREPLAY=YES; fi; done  # B8-SP hook
if $WATCH; then xcodebuild -showsdks 2>/dev/null | grep -- '-sdk watchos' >/dev/null || fail "watchOS isn't installed in Xcode. Xcode > Settings > Components > watchOS 27 > Get, then run this again."; export DUO_WATCH=YES; else unset DUO_WATCH; fi  # B8-WCH hook

# --- 1. Bundle ID: keep yours; make one if there is none yet. ------------------------------------
[ -f "$LOCAL" ] || cp Config/Signing.local.xcconfig.example "$LOCAL"
BUNDLE_ID="$(sed -n 's/^[[:space:]]*PRODUCT_BUNDLE_IDENTIFIER[[:space:]]*=[[:space:]]*//p' "$LOCAL" | tail -1 | tr -d '[:space:]')"
case "$BUNDLE_ID" in
  ""|com.example.*)
    USERPART="$(id -un | tr '[:upper:]' '[:lower:]' | tr -cd 'a-z0-9')"
    BUNDLE_ID="com.${USERPART:-me}.apexduoview"
    sed -i '' '/^[[:space:]]*PRODUCT_BUNDLE_IDENTIFIER[[:space:]]*=/d' "$LOCAL"
    printf 'PRODUCT_BUNDLE_IDENTIFIER = %s\n' "$BUNDLE_ID" >> "$LOCAL"
    say "Set a bundle ID of your own in $LOCAL."
    ;;
  *) say "Using the bundle ID already in $LOCAL." ;;
esac

# --- 2. Signing team. ---------------------------------------------------------------------------
TEAM="$(sed -n 's/^[[:space:]]*DEVELOPMENT_TEAM[[:space:]]*=[[:space:]]*//p' "$LOCAL" | tail -1 | tr -d '[:space:]')"
case "$TEAM" in ""|YOURTEAMID) TEAM="" ;; esac
if [ -z "$TEAM" ]; then
  # The team Xcode knows from your Apple ID.
  for KEY in IDEProvisioningTeamByIdentifier IDEProvisioningTeams; do
    TEAM="$(defaults read com.apple.dt.Xcode "$KEY" 2>/dev/null | sed -n 's/.*teamID = "\{0,1\}\([A-Z0-9]\{10\}\)"\{0,1\};.*/\1/p' | head -1 || true)"
    [ -n "$TEAM" ] && break
  done
fi
if [ -z "$TEAM" ]; then
  # Or the team of an Apple Development certificate on this Mac (its OU field).
  TEAM="$(security find-certificate -c "Apple Development" -p 2>/dev/null \
          | openssl x509 -noout -subject 2>/dev/null \
          | sed -n 's/.*OU[[:space:]]*=[[:space:]]*\([A-Z0-9]\{10\}\).*/\1/p' | head -1 || true)"
fi
[ -n "$TEAM" ] || fail "No signing team found. In Xcode: Settings… > Accounts > + > Apple ID, sign in, close Settings, then run this again."
sed -i '' '/^[[:space:]]*DEVELOPMENT_TEAM[[:space:]]*=/d' "$LOCAL"
printf 'DEVELOPMENT_TEAM = %s\n' "$TEAM" >> "$LOCAL"
say "Saved your signing team in $LOCAL."

# --- 3. The phone. ------------------------------------------------------------------------------
say "Looking for your phone…"
xcrun devicectl list devices --json-output "$TMP/devices.json" >/dev/null 2>&1 || true
[ -s "$TMP/devices.json" ] || fail "Couldn't list devices. Is the phone plugged in and unlocked?"
PICK="$(/usr/bin/python3 - "$TMP/devices.json" "${DUO_DEVICE:-}" <<'PY'
import json, sys
try:
    devices = json.load(open(sys.argv[1]))["result"]["devices"]
except Exception:
    devices = []
want = sys.argv[2] if len(sys.argv) > 2 else ""  # DUO_DEVICE=<udid> picks one phone exactly
best = None
for d in devices:
    hw, conn, dev = d.get("hardwareProperties", {}), d.get("connectionProperties", {}), d.get("deviceProperties", {})
    if hw.get("platform") != "iOS" or not hw.get("udid"):
        continue
    # Only a real phone: never a simulator, whatever this Xcode calls one.
    reality = hw.get("reality")
    if reality and reality != "physical":
        continue
    names = " ".join(str(x) for x in (hw.get("deviceType"), hw.get("productType"), hw.get("marketingName"),
                                      dev.get("name"), hw.get("platform"))).lower()
    if "simulator" in names:
        continue
    if not conn.get("pairingState") and not conn.get("transportType"):
        continue
    if want and hw["udid"] != want:
        continue
    # The iPhone Duo first (iPhone19,4, or "Duo" in its name), then a phone that is reachable
    # now, then a cable, then an open connection. A paired phone that is off or away is "unavailable".
    is_duo = hw.get("productType") == "iPhone19,4" or "duo" in str(dev.get("name", "")).lower()
    reachable = conn.get("tunnelState") not in (None, "unavailable")
    score = (is_duo * 100 + reachable * 10 + (conn.get("transportType") == "wired") * 2
             + (conn.get("tunnelState") == "connected"))
    if best is None or score > best[0]:
        model = ("iPhone Duo" if is_duo else (hw.get("marketingName") or hw.get("productType") or "iPhone")).replace(" ", "_")
        best = (score, hw["udid"], dev.get("developerModeStatus", ""), conn.get("pairingState", ""), model)
if best:
    print(best[1], best[2] or "-", best[3] or "-", best[4])
PY
)"
[ -n "$PICK" ] || fail "No real iPhone found (simulators are skipped). Plug the phone in with a cable, unlock it, tap Trust, wait until Xcode > Window > Devices and Simulators lists it, then run this again."
read -r UDID DEVMODE PAIRED MODEL <<<"$PICK"
[ "$PAIRED" = "unpaired" ] && fail "The phone isn't paired with this Mac yet. Unlock it, tap Trust, then run this again."
say "Found your phone: ${MODEL//_/ }. If that is not your iPhone Duo, run: DUO_DEVICE=<its id from 'xcrun devicectl list devices'> bash scripts/install-on-duo.sh"
if [ "$DEVMODE" = "disabled" ]; then
  # iOS only shows the Developer Mode switch after a Mac has tried to put an app on the phone,
  # so carry on: this attempt is what makes it appear.
  printf '\nDeveloper Mode is off on the phone. This run will try anyway, which makes the switch appear.\n'
  printf 'Afterwards: on the phone, Settings > Privacy & Security > Developer Mode (at the bottom) > on,\n'
  printf 'let it restart, tap Turn On, then run this script again.\n'
fi

# --- 4. Project, build, install, open. -----------------------------------------------------------
say "Regenerating the Xcode project…"
xcodegen generate --quiet

# xcodebuild must see the phone as a place to build for; when it doesn't, say why in plain words
# instead of failing inside the build.
xcodebuild -project DuoApp.xcodeproj -scheme DuoApp -showdestinations > "$TMP/destinations.txt" 2>&1 || true
if ! grep -q "id:$UDID" "$TMP/destinations.txt"; then
  # What the phone itself reports, in plain words (nothing private: no IDs, names or tokens).
  /usr/bin/python3 - "$TMP/devices.json" "$UDID" <<'PY' || true
import json, sys
try:
    devices = json.load(open(sys.argv[1]))["result"]["devices"]
except Exception:
    sys.exit(0)
for dev in devices:
    hw = dev.get("hardwareProperties", {}) or {}
    if hw.get("udid") != sys.argv[2]:
        continue
    props = dev.get("deviceProperties", {}) or {}
    conn = dev.get("connectionProperties", {}) or {}
    print()
    print("What the phone reports:")
    print("  iOS version:        ", props.get("osVersionNumber", "unknown"))
    print("  Developer Mode:     ", props.get("developerModeStatus", "unknown"))
    print("  Developer tools on: ", props.get("ddiServicesAvailable", "unknown"))
    print("  Connection:         ", conn.get("transportType", "unknown"), "/", conn.get("tunnelState", "unknown"))
    if props.get("developerModeStatus") not in (None, "enabled"):
        print("  -> Turn on Developer Mode: phone Settings > Privacy & Security > Developer Mode.")
    if props.get("ddiServicesAvailable") is False:
        print("  -> Xcode hasn't set the phone up for building yet: open Xcode > Window > Devices and")
        print("     Simulators with the phone unlocked and plugged in, and wait for it to finish.")
PY
  # Xcode's own reason, if it lists the phone as one it can't use.
  REASON="$(grep -i "$UDID" "$TMP/destinations.txt" | sed -n 's/.*error:\([^}]*\).*/\1/p' | head -1 || true)"
  [ -n "$REASON" ] && printf '\nXcode says: %s\n' "$REASON"
  cat <<'TXT'

Xcode can see your phone but can't build for it yet. Usually one of these:
  - The phone is locked, or the cable connection dropped: unlock it and keep it unlocked.
  - The phone updated iOS and Xcode is still preparing it: open Xcode > Window > Devices and
    Simulators, click your phone, and wait until it no longer says "Preparing" or "Copying".
  - A yellow warning there (for example an iOS version Xcode doesn't support yet, or Developer
    Mode off): do what it says.
TXT
  fail "The phone isn't ready to build for. Fix what Devices and Simulators shows, then run this again."
fi

say "Building for the phone (the first time takes a few minutes)…"
mkdir -p "$OUT"
if ! xcodebuild -project DuoApp.xcodeproj -scheme DuoApp -configuration Debug \
      -destination "id=$UDID" -derivedDataPath "$OUT" \
      -allowProvisioningUpdates -allowProvisioningDeviceRegistration \
      DUO_COMMIT="$(git rev-parse --short HEAD 2>/dev/null || true)" \
      $( [ "$SHAREPLAY" = YES ] && echo DUO_SHAREPLAY=YES ) \
      build > "$OUT/build.log" 2>&1; then
  echo
  grep -E "error:|failed|Provisioning|signing|Signing" "$OUT/build.log" | grep -v "^note:" | sort -u | head -25 \
    | sed -e "s|$TEAM|<team>|g" -e "s|$BUNDLE_ID|<bundle id>|g" -e "s|$UDID|<phone>|g" -e "s|$HOME|~|g" \
          -e 's|including "[^"]*"|including <your team>|g'
  if grep -q "do not support the Group Activities capability" "$OUT/build.log"; then  # B8-SP hook
    printf '\nYour Apple account is a free one, which cannot sign SharePlay. Run this script without --shareplay\n(Watch together stays off in that copy; everything else works).\n'  # B8-SP hook
  fi  # B8-SP hook
  if $WATCH; then printf '\nWith --watch, signing also needs the watch app ID (your bundle ID + .watchkitapp) and the watch\nregistered to your team. If the lines above name the watch: open DuoApp.xcodeproj in Xcode, choose\nthe DuoWatch scheme and your watch, run it once, then run this again.\n'; fi  # B8-WCH hook
  fail "The build failed (lines above; the full log is $OUT/build.log). Copy the lines above to Claude."
fi
WARNINGS="$(grep -c ": warning:" "$OUT/build.log" || true)"
say "Built. Warnings: ${WARNINGS:-0}."

APP="$OUT/Build/Products/Debug-iphoneos/DuoApp.app"
[ -d "$APP" ] || fail "The build finished but the app wasn't where expected ($APP)."

say "Installing on the phone…"
xcrun devicectl device install app --device "$UDID" "$APP" > "$TMP/install.log" 2>&1 \
  || { sed -e "s|$UDID|<phone>|g" -e "s|$BUNDLE_ID|<bundle id>|g" "$TMP/install.log" | tail -15; fail "Installing failed (lines above)."; }

say "Opening Apex DuoView…"
if ! xcrun devicectl device process launch --device "$UDID" "$BUNDLE_ID" > "$TMP/launch.log" 2>&1; then
  cat <<'TXT'

The app is installed but the phone wouldn't open it yet. That is normal the first time with a free
Apple ID. On the phone: Settings > General > VPN & Device Management > tap your Apple ID under
"Developer App" > Trust. Then tap the Apex DuoView icon on the home screen.
TXT
  exit 0
fi

cat <<'TXT'

Done: Apex DuoView is open on your phone.
With a free Apple ID it stops opening after 7 days; just run this script again.
TXT
if $WATCH; then printf '\nThe watch app is inside it. On the phone, open the Watch app > My Watch > Apex DuoView > Install\n(it installs by itself if Automatic App Install is on), then open it on the watch.\n'; fi  # B8-WCH hook
