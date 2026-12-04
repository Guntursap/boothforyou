#!/usr/bin/env bash
# Keeps exactly one `flutter run` alive for the preview loop.
#
# HyperOS on 3810b0e kills the debug app while it idles (measured four
# times: `Lost connection to device`, no am_kill record, app restarted as
# the top activity) and the USB link has dropped once. Both take
# `flutter run` down, so the loop waits for the device and restarts the
# run. `tools/preview.sh stop` kills this process group.
set -u
# The pipeline's `tail -f` survives a killed `flutter run`; killing the
# process group on exit (we are its leader, via setsid) reaps it, so a
# stop does not leave tail processes holding the FIFO.
trap 'kill 0' EXIT TERM INT
SERIAL="${PREVIEW_DEVICE:-3810b0e}"
RUN_IN=preview/.run_in
layout="${1:-polaroid_1}"

while :; do
  if [ "$(adb -s "$SERIAL" get-state 2>/dev/null)" != "device" ]; then
    echo "--- waiting for $SERIAL"
    sleep 10
    continue
  fi
  defs=()
  if [ -n "${PREVIEW_SKIN:-}" ]; then
    defs+=(--dart-define=PREVIEW_SKIN="$PREVIEW_SKIN")
  fi
  if [ -n "${PREVIEW_LOCALE:-}" ]; then
    defs+=(--dart-define=PREVIEW_LOCALE="$PREVIEW_LOCALE")
  fi
  if [ -n "${PREVIEW_ALL:-}" ]; then
    defs+=(--dart-define=PREVIEW_ALL="$PREVIEW_ALL")
  fi
  if [ -n "${PREVIEW_FULL:-}" ]; then
    defs+=(--dart-define=PREVIEW_FULL="$PREVIEW_FULL")
  fi
  tail -f "$RUN_IN" | flutter run -d "$SERIAL" \
    --dart-define=PREVIEW=true --dart-define=PREVIEW_LAYOUT="$layout" \
    "${defs[@]}"
  echo '--- flutter run ended, restarting in 5s'
  sleep 5
done
