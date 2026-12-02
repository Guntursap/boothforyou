#!/usr/bin/env python3
"""Capture every plain-skin layout preview in one build.

Starts tools/preview.sh run with PREVIEW_ALL=1, watches `[preview-all] <id>`
logcat lines, and screenshots each layout into <ours>/<id>.png.

    python3 tools/capture_plain_app.py [--force] [--timeout SECONDS]
                                       [--layouts id1,id2]
"""

import argparse
import json
import os
import re
import subprocess
import sys
import time
from datetime import datetime, timezone

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TEMPLATES = os.path.join(ROOT, "assets", "templates", "templates.json")
PREVIEW = os.path.join(ROOT, "tools", "preview.sh")
ID_RE = re.compile(r"\[preview-all\]\s+(\S+)")
PNG_MAGIC = b"\x89PNG\r\n\x1a\n"


def now_iso():
    return datetime.now(timezone.utc).isoformat(timespec="seconds")


def expected_ids():
    with open(TEMPLATES, encoding="utf-8") as f:
        return sorted({t["id"] for t in json.load(f)["templates"]})


def atomic_write(path, data):
    tmp = path + ".tmp"
    with open(tmp, "wb") as f:
        f.write(data)
    os.replace(tmp, path)


def load_index(path):
    try:
        with open(path, encoding="utf-8") as f:
            idx = json.load(f)
        layouts = idx.get("layouts") or {}
        return idx, {str(k): str(v) for k, v in layouts.items()}
    except (OSError, ValueError, AttributeError):
        return {}, {}


def save_index(path, device, layouts):
    atomic_write(
        path,
        json.dumps(
            {
                "device": device,
                "captured_at": now_iso(),
                "layouts": {k: layouts[k] for k in sorted(layouts)},
            },
            indent=2,
        ).encode("utf-8"),
    )


def adb(args, serial, timeout):
    return subprocess.run(
        ["adb", "-s", serial, *args],
        stdout=subprocess.PIPE,
        stderr=subprocess.DEVNULL,
        timeout=timeout,
    )


def preview(cmd, serial):
    env = dict(os.environ)
    env.update(
        {
            "PREVIEW_DEVICE": serial,
            "PREVIEW_SKIN": os.environ.get("PREVIEW_SKIN") or "plain",
            "PREVIEW_LOCALE": "id",
            "PREVIEW_ALL": "1",
        }
    )
    return subprocess.run(
        [PREVIEW, cmd],
        cwd=ROOT,
        env=env,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )


def parse_ids(text, known):
    """Yield layout ids in log order, ignoring ids not in the template list."""
    for m in ID_RE.finditer(text):
        lid = m.group(1)
        if lid in known:
            yield lid


def screencap(serial):
    for _ in range(2):
        try:
            r = adb(["exec-out", "screencap", "-p"], serial, 15)
        except (subprocess.TimeoutExpired, OSError):
            continue
        if r.returncode == 0 and r.stdout.startswith(PNG_MAGIC):
            return r.stdout
    return None


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--force", action="store_true", help="recapture existing PNGs")
    ap.add_argument("--timeout", type=float, default=1800, help="seconds (1800)")
    ap.add_argument("--layouts", help="comma-separated subset of layout ids")
    args = ap.parse_args()

    serial = os.environ.get("PREVIEW_DEVICE") or "192.168.240.112:5555"
    ours = os.environ.get("PREVIEW_OURS") or os.path.join(ROOT, "preview", "plain")

    all_ids = expected_ids()
    if args.layouts:
        requested = [s.strip() for s in args.layouts.split(",") if s.strip()]
        unknown = [i for i in requested if i not in set(all_ids)]
        if unknown:
            print("unknown layout ids: " + ", ".join(unknown), file=sys.stderr)
            return 1
        expected = sorted(set(requested))
    else:
        expected = all_ids

    index_path = os.path.join(ours, "index.json")
    _, layouts = load_index(index_path)

    def done(lid):
        return os.path.isfile(os.path.join(ours, lid + ".png"))

    todo = {lid for lid in expected if args.force or not done(lid)}
    total = len(expected)

    try:
        try:
            preview("stop", serial)
        except OSError:
            pass
        os.makedirs(ours, exist_ok=True)
        try:
            adb(["logcat", "-c"], serial, 10)
        except (subprocess.TimeoutExpired, OSError):
            pass

        if not todo:
            print(f"all {total} layouts already captured")
            return 0

        preview("run", serial)

        start = time.monotonic()
        last_progress = start
        # The preview cycles every template regardless of --layouts, so a
        # subset can wait a full cycle (~3 s per layout) between hits.
        idle_limit = max(90.0, 3.5 * len(all_ids))
        failed = set()
        seen = set()

        while todo:
            if time.monotonic() - start > args.timeout:
                print(f"timeout after {args.timeout:.0f}s", file=sys.stderr)
                break
            if seen and time.monotonic() - last_progress > idle_limit:
                print(f"no new layout for {idle_limit:.0f}s", file=sys.stderr)
                break

            try:
                r = adb(["logcat", "-d", "-s", "flutter:I"], serial, 10)
                text = r.stdout.decode("utf-8", "replace")
            except (subprocess.TimeoutExpired, OSError):
                text = ""
            ids = list(parse_ids(text, set(all_ids)))
            seen |= set(ids)

            # Only the newest line matches the frame on screen; older ids in
            # the buffer are history and will come around again next cycle.
            for lid in ids[-1:]:
                if lid not in todo:
                    break
                time.sleep(1.2)
                data = screencap(serial)
                if data is None:
                    failed.add(lid)
                    todo.discard(lid)
                    print(f"failed {lid}", file=sys.stderr)
                    continue
                atomic_write(os.path.join(ours, lid + ".png"), data)
                layouts[lid] = now_iso()
                save_index(index_path, serial, layouts)
                todo.discard(lid)
                last_progress = time.monotonic()
                print(f"capture {lid} ({len(expected) - len(todo) - len(failed)}/{total})")
                if not todo:
                    break

            if todo:
                time.sleep(0.5)

        elapsed = time.monotonic() - start
        captured = [lid for lid in expected if lid not in todo and lid not in failed]
        missing = [lid for lid in expected if lid in todo or lid in failed]
        print(f"captured {len(captured)}/{total} in {elapsed:.0f}s")
        if missing:
            print("missing: " + ", ".join(missing))
        return 0 if not missing else 1
    except KeyboardInterrupt:
        print("interrupted", file=sys.stderr)
        return 1
    finally:
        try:
            preview("stop", serial)
        except Exception:
            pass


if __name__ == "__main__":
    sys.exit(main())
