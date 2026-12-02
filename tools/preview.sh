#!/usr/bin/env bash
# Per-layout parity loop against the app running on the phone.
#
#   tools/preview.sh run [layout]            # own a flutter run (defines kept)
#   tools/preview.sh stop                    # kill that run + force-stop app
#   tools/preview.sh attach                  # appId/deviceId/supportsRestart
#   tools/preview.sh reload                  # hot reload (0 ok, 3 press r)
#   tools/preview.sh restart                 # hot restart
#   tools/preview.sh capture <name>          # preview/<name>.png + measured bbox
#   tools/preview.sh shot <name> [--ref f]   # capture + contact sheet
#   tools/preview.sh deploy <layout> [--zoom N] [--chrome 1]
#
# Nothing here rebuilds except `deploy`, which replaces the installed app.
# Geometry iteration is `reload` + `capture`; layout/zoom/chrome are
# compile-time (`--dart-define`) and therefore deploy-only.
#
# Once per device, before the first capture:
#   adb -s $SERIAL shell settings put system show_touches 0
#   adb -s $SERIAL shell settings put system screen_off_timeout 1800000
#   adb -s $SERIAL shell wm dismiss-keyguard
#   adb -s $SERIAL shell cmd deviceidle whitelist +$PKG
#   adb -s $SERIAL shell settings put global stay_on_while_plugged_in 3
# The whitelist matters on MIUI/HyperOS: without it the system kills the
# debug app while it sits idle, `flutter run` prints "Lost connection to
# device" and exits (measured twice on 3810b0e).
set -euo pipefail

# Device override: `PREVIEW_DEVICE=<id> tools/preview.sh ...` (WayDroid is
# 192.168.240.112:5555 and renders the same 480x1080 as the reference
# captures, so parity numbers line up 1:1 there).
SERIAL="${PREVIEW_DEVICE:-3810b0e}"
PKG=com.boothforyou.app
OUT=preview
RUN_LOG=$OUT/.run.log
RUN_IN=$OUT/.run_in
RUN_PID=$OUT/.run_pid
mkdir -p "$OUT"

case "${1:-}" in
  run)
    layout="${2:-polaroid_1}"
    rm -f "$RUN_IN" "$RUN_PID"
    mkfifo "$RUN_IN"
    : > "$RUN_LOG"
    printf '%s' "$layout" > "$OUT/.layout"
    # The supervisor keeps one `flutter run` alive (waits for the device,
    # restarts the run when HyperOS kills the app); `stop` kills its group.
    setsid "$(dirname "$0")/preview_supervisor.sh" "$layout" \
      >> "$RUN_LOG" 2>&1 &
    sleep 1
    pgrep -f "preview_supervisor.sh $layout" | head -1 > "$RUN_PID"
    for _ in $(seq 1 600); do
      if grep -q "Flutter run key commands" "$RUN_LOG"; then
        echo "preview run ready (pid $(cat "$RUN_PID"))"
        exit 0
      fi
      sleep 1
    done
    echo "preview run did not start; log tail:" >&2
    tail -20 "$RUN_LOG" >&2
    exit 1
    ;;
  stop)
    if [ -f "$RUN_PID" ]; then
      kill -- "-$(cat "$RUN_PID")" 2>/dev/null || kill "$(cat "$RUN_PID")" 2>/dev/null || true
    fi
    rm -f "$RUN_PID" "$RUN_IN"
    adb -s "$SERIAL" shell am force-stop "$PKG" || true
    ;;
  attach)
    dart run tools/hot_reload.dart check
    ;;
  reload|restart)
    # An owned `flutter run` keeps this session's --dart-define (an attach
    # restart recompiles without them and drops the preview root), and its
    # own kernel service is the only one that recompiles changed libraries
    # (attach reported "Reloaded 0 libraries" on this device).
    if [ -f "$RUN_PID" ] && kill -0 "$(cat "$RUN_PID")" 2>/dev/null; then
      if [ "$1" = restart ]; then key=R; else key=r; fi
      before=$(grep -cE "Reloaded |Restarted application" "$RUN_LOG" || true)
      printf '%s\n' "$key" > "$RUN_IN"
      for _ in $(seq 1 180); do
        now=$(grep -cE "Reloaded |Restarted application" "$RUN_LOG" || true)
        if [ "$now" -gt "$before" ]; then break; fi
        sleep 1
      done
      grep -E "Reloaded |Restarted application|Error" "$RUN_LOG" | tail -2
      exit 0
    fi
    dart run tools/hot_reload.dart "$1"
    ;;
  capture)
    name="${2:?usage: preview.sh capture <name>}"
    adb -s "$SERIAL" exec-out screencap -p > "$OUT/$name.png"
    # The layout id sets the design size and the slot rects used to find
    # each frame; it is written by run/deploy.
    if [ -s "$OUT/.layout" ]; then
      python3 tools/canvas_bbox.py --layout "$(cat "$OUT/.layout")" \
        "$OUT/$name.png"
    else
      python3 tools/canvas_bbox.py --design 1080 1290 "$OUT/$name.png"
    fi
    ;;
  shot)
    name="${2:?usage: preview.sh shot <name> [--ref ref.png]}"
    ref="ref_thanksgiving/polaroid_1.png"
    if [ "${3:-}" = "--ref" ]; then ref="${4:?missing ref path}"; fi
    "$0" capture "$name"
    python3 tools/contact.py --ref "$ref" --shot "$OUT/$name.png" \
      --out "$OUT/cmp_$name.png"
    ;;
  deploy)
    layout="${2:?usage: preview.sh deploy <layoutId> [--zoom N] [--chrome 1]}"
    printf '%s' "$layout" > "$OUT/.layout"
    args=(--target-platform android-arm64 "--dart-define=PREVIEW_LAYOUT=$layout")
    shift 2
    while [ $# -gt 0 ]; do
      case "$1" in
        --zoom) args+=("--dart-define=PREVIEW_ZOOM=$2"); shift 2 ;;
        --chrome) args+=("--dart-define=PREVIEW_CHROME=$2"); shift 2 ;;
        *) echo "unknown option: $1" >&2; exit 2 ;;
      esac
    done
    freq=$(adb -s "$SERIAL" shell getprop ro.product.cpu.abi | tr -d '\r')
    echo "device abi: $freq (targeting android-arm64)"
    flutter build apk --debug "${args[@]}"
    adb -s "$SERIAL" install -r build/app/outputs/flutter-apk/app-debug.apk
    echo
    echo "now start it once in your shell:"
    echo "  flutter run -d $SERIAL --dart-define=PREVIEW_LAYOUT=$layout"
    ;;
  *)
    sed -n '2,20p' "$0"
    exit 2
    ;;
esac
