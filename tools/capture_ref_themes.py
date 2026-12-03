#!/usr/bin/env python3
"""Capture referensi 77 skin tema (ber-header/footer) dari app asli JemBooth.

Satu sapuan carousel dari tile pertama ke kanan. Tiap tile yang labelnya
cocok dengan `name` di `assets/templates/skins/themes.json` dan belum
tercatat:

  1. crop tile-nya dari screenshot layar penuh -> `ref_themes/_tiles/<id>.png`
     (bukti ukuran mini di carousel),
  2. tap tile, tunggu kanvas stabil, `screencap` -> `ref_themes/<id>/editor.png`,
  3. lanjut sapuan dari posisi itu.

Label tile adalah sumber kebenaran (`norm(name)`); label yang tidak cocok
dengan satu pun `name` tema dicatat di `ref_themes/unmatched.json` dan tidak
ditebak.

    python3 tools/capture_ref_themes.py [--out ref_themes] [--resume]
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
THEMES_JSON = os.path.join(ROOT, "assets", "templates", "skins", "themes.json")
SKINS_JSON = os.path.join(ROOT, "assets", "templates", "skins.json")
PKG = "com.anggastudio.jembooth"
ACTIVITY = f"{PKG}/.MainActivity"
PNG_MAGIC = b"\x89PNG\r\n\x1a\n"
BOUNDS_RE = re.compile(r"\[(-?\d+),(-?\d+)\]\[(-?\d+),(-?\d+)\]")
MAX_SWIPES = 220
TIME_BUDGET_S = 40 * 60
LAYOUT_ID = "strip_classic_3"
LAYOUT_LABEL = "Classic Strip"
DESIGN = (600.0, 1800.0)


def now_iso():
    return datetime.now(timezone.utc).isoformat(timespec="seconds")


class Device:
    def __init__(self, serial):
        self.serial = serial

    def shell(self, *args, timeout=90):
        try:
            return subprocess.run(
                ["adb", "-s", self.serial, "shell", *args],
                capture_output=True,
                timeout=timeout,
            ).stdout.decode("utf-8", "replace")
        except subprocess.TimeoutExpired:
            return ""

    def png(self, path=None):
        try:
            data = subprocess.run(
                ["adb", "-s", self.serial, "exec-out", "screencap", "-p"],
                capture_output=True,
                timeout=90,
            ).stdout
        except subprocess.TimeoutExpired:
            return None
        if not data.startswith(PNG_MAGIC):
            return None
        if path:
            tmp = path + ".tmp"
            with open(tmp, "wb") as f:
                f.write(data)
            os.replace(tmp, path)
        return data

    def nodes(self):
        self.shell("uiautomator", "dump", "/sdcard/_ref_ui.xml")
        xml = self.shell("cat", "/sdcard/_ref_ui.xml", timeout=60)
        out = []
        for tag in re.finditer(r"<node[^>]*>", xml):
            t = tag.group(0)
            m = BOUNDS_RE.search(t)
            if not m:
                continue
            desc = re.search(r'content-desc="([^"]*)"', t)
            out.append(
                {
                    "desc": _unescape(desc.group(1)) if desc else "",
                    "box": tuple(int(g) for g in m.groups()),
                }
            )
        return out

    def tap(self, x, y):
        self.shell("input", "tap", str(int(x)), str(int(y)))

    def swipe_left(self, y, ms=200):
        self.shell("input", "swipe", "450", str(int(y)), "60", str(int(y)), str(ms))

    def swipe_right(self, y, ms=200):
        self.shell("input", "swipe", "60", str(int(y)), "450", str(int(y)), str(ms))

    def back(self):
        self.shell("input", "keyevent", "4")

    def focused(self):
        out = self.shell("dumpsys", "window", timeout=60)
        return any(PKG in line for line in out.splitlines()
                   if "mCurrentFocus" in line)

    def size(self):
        m = re.search(r"(\d+)x(\d+)", self.shell("wm", "size", timeout=30))
        return (int(m.group(1)), int(m.group(2))) if m else (480, 1080)


def _unescape(s):
    return s.replace("&#10;", "\n").replace("&amp;", "&").replace("&apos;", "'")


def center(node):
    x1, y1, x2, y2 = node["box"]
    return (x1 + x2) / 2, (y1 + y2) / 2


def find(nodes, desc):
    return next((n for n in nodes if n["desc"] == desc), None)


def tiles(nodes):
    """Carousel tiles: content-desc `Nama\\nNama`, tinggi 80..200 px."""
    return [
        n
        for n in nodes
        if "\n" in n["desc"] and 80 <= n["box"][3] - n["box"][1] <= 200
    ]


def carousel_y(tile_nodes, default=680):
    if not tile_nodes:
        return default
    return int(sum((t["box"][1] + t["box"][3]) // 2 for t in tile_nodes)
               / len(tile_nodes))


def norm(s):
    return re.sub(r"[^a-z0-9]", "", s.lower())


def label_of(tile):
    return norm(tile["desc"].split("\n")[0])


def crop(src, dst, box):
    """Potong `box`; tile yang terpotong tepi layar dilewati (bukan cacat)."""
    try:
        from PIL import Image
    except ImportError:
        return False
    x1, y1, x2, y2 = box
    if x2 - x1 < 8 or y2 - y1 < 8:
        return False
    try:
        Image.open(src).crop(box).save(dst)
    except (ValueError, OSError):
        return False
    return True


def canvas_viewport(nodes, width):
    """Rect kanvas di layar editor, dibaca dari aspect-nya (600x1800)."""
    want = DESIGN[0] / DESIGN[1]
    best = None
    for n in nodes:
        x1, y1, x2, y2 = n["box"]
        w, h = x2 - x1, y2 - y1
        if h <= 0 or w < 0.3 * width or y1 < 100 or y2 > 960:
            continue
        if abs((w / h) / want - 1) > 0.06:
            continue
        # Wrapper editor bisa punya aspect sama tapi lebih besar; kanvas
        # aslinya yang terkecil di atas lebar minimum.
        if best is None or w * h < (best["box"][2] - best["box"][0]) * (
                best["box"][3] - best["box"][1]):
            best = n
    return best


def load_names(path):
    with open(path, encoding="utf-8") as f:
        data = json.load(f)
    skins = data["skins"] if isinstance(data, dict) else data
    return [(s["id"], s.get("name", s["id"])) for s in skins]


class Capture:
    def __init__(self, dev, out, project_label):
        self.dev = dev
        self.out = out
        self.project_label = project_label
        self.width = dev.size()[0]
        self.project_title = None

    def project_tile(self, nodes):
        best = None
        for n in nodes:
            if self.project_title and self.project_title not in n["desc"]:
                continue
            if not self.project_title and self.project_label not in n["desc"]:
                continue
            x1, y1, x2, y2 = n["box"]
            if x2 - x1 < 150 or y2 - y1 < 150:
                continue
            if best is None or (y1, x1) < (best["box"][1], best["box"][0]):
                best = n
        return best

    def shot(self, path):
        return self.dev.png(path) is not None

    def set_layout(self):
        """Tab Layout -> tile `Classic Strip`, lalu cek aspect kanvas."""
        tab = find(self.dev.nodes(), "Layout")
        if tab is None:
            return False
        self.dev.tap(*center(tab))
        time.sleep(2)
        for _ in range(40):
            nodes = self.dev.nodes()
            if canvas_viewport(nodes, self.width) is not None:
                return True
            layout_tiles = [
                n for n in nodes
                if re.match(r"^[^,\n]+, \d+ foto$", n["desc"])
            ]
            target = next(
                (
                    n
                    for n in layout_tiles
                    if n["desc"].split(",")[0].strip() == LAYOUT_LABEL
                    and n["box"][0] >= 8
                    and n["box"][2] <= self.width - 8
                ),
                None,
            )
            if target is not None:
                self.dev.tap(*center(target))
                time.sleep(3)
                if canvas_viewport(self.dev.nodes(), self.width) is not None:
                    return True
                continue
            if not layout_tiles:
                time.sleep(1)
                continue
            y = int(sum((t["box"][1] + t["box"][3]) // 2 for t in layout_tiles)
                    / len(layout_tiles))
            self.dev.swipe_left(y)
            time.sleep(0.8)
        return False

    def open_project(self):
        """Home -> editor, tab Bingkai aktif."""
        if find(self.dev.nodes(), "Bingkai") is None:
            nodes = self.dev.nodes()
            proj = self.project_tile(nodes)
            if proj is None:
                return False
            if not self.project_title:
                self.project_title = proj["desc"].split("\n")[0]
            self.dev.tap(*center(proj))
            time.sleep(3)
        tab = find(self.dev.nodes(), "Bingkai")
        if tab is None:
            return False
        self.dev.tap(*center(tab))
        time.sleep(2)
        return True

    def rewind(self):
        """Geser carousel balik ke tile pertama (label kiri berhenti berubah)."""
        last = None
        for _ in range(40):
            nodes = self.dev.nodes()
            tiles_now = tiles(nodes)
            if not tiles_now:
                return False
            first = min(tiles_now, key=lambda t: t["box"][0])
            if label_of(first) == last:
                return True
            last = label_of(first)
            self.dev.swipe_right(carousel_y(tiles_now))
            time.sleep(0.8)
        return True

    def relaunch(self):
        self.dev.shell("am", "force-stop", PKG, timeout=60)
        time.sleep(1)
        self.dev.shell("am", "start", "-W", "-n", ACTIVITY, timeout=120)
        time.sleep(3)
        return self.open_project()


def save_json(path, data):
    tmp = path + ".tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=2, ensure_ascii=False)
    os.replace(tmp, path)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--device", default=os.environ.get(
        "PREVIEW_DEVICE", "192.168.240.112:5555"))
    ap.add_argument("--out", default=os.path.join(ROOT, "ref_themes"))
    ap.add_argument("--project-label", default="Diedit")
    ap.add_argument("--resume", action="store_true",
                    help="pertahankan entri index.json yang sudah ada")
    ap.add_argument("--no-relaunch", action="store_true",
                    help="pakai editor yang sedang terbuka (jangan force-stop)")
    ap.add_argument("--skins", default="",
                    help="batasi ke id tema ini (dipisah koma), mis. party_ticket")
    args = ap.parse_args()

    names = load_names(THEMES_JSON)
    only = {s for s in args.skins.split(",") if s}
    if only:
        unknown = only - {sid for sid, _ in names}
        if unknown:
            sys.exit(f"id tidak ada di themes.json: {sorted(unknown)}")
        names = [(sid, name) for sid, name in names if sid in only]
    by_label = {norm(name): sid for sid, name in names}
    # Label skin legacy/`plain` di carousel yang sama bukan cacat: keduanya
    # sudah punya referensi sendiri (`ref_skins/`).
    other_labels = {norm(name) for sid, name in load_names(SKINS_JSON)}
    dev = Device(args.device)
    os.makedirs(args.out, exist_ok=True)
    tiles_dir = os.path.join(args.out, "_tiles")
    os.makedirs(tiles_dir, exist_ok=True)
    index_path = os.path.join(args.out, "index.json")
    index = {
        "device": args.device,
        "screen": list(dev.size()),
        "captured_at": now_iso(),
        "layout": LAYOUT_ID,
        "canvas_rect": None,
        "skins": {},
        "unmatched": {},
    }
    if args.resume and os.path.exists(index_path):
        with open(index_path, encoding="utf-8") as f:
            old = json.load(f)
        index["skins"] = old.get("skins", {})
        index["unmatched"] = old.get("unmatched", {})
        index["canvas_rect"] = old.get("canvas_rect")
        index["project"] = old.get("project")

    cap = Capture(dev, args.out, args.project_label)
    entered = cap.open_project() if args.no_relaunch else cap.relaunch()
    if not entered:
        print("gagal masuk editor/Bingkai", file=sys.stderr)
        return 1
    index["project"] = cap.project_title
    if not cap.set_layout():
        print(f"gagal memilih layout {LAYOUT_LABEL}", file=sys.stderr)
        return 1
    viewport = canvas_viewport(dev.nodes(), cap.width)
    if viewport is None:
        print(f"kanvas {LAYOUT_LABEL} tidak terdeteksi", file=sys.stderr)
        return 1
    index["canvas_rect"] = list(viewport["box"])
    print(f"layout {LAYOUT_LABEL}, kanvas {viewport['box']}")
    bingkai = find(dev.nodes(), "Bingkai")
    if bingkai is not None:
        dev.tap(*center(bingkai))
        time.sleep(2)
    print("mundur ke tile pertama:", cap.rewind())

    # Kembali ke tile pertama: swipe kiri berulang sampai tidak ada perubahan
    # label tile paling kiri (carousel berhenti di ujung kiri).
    start = time.time()
    theme_ids = {sid for sid, _ in names}
    done = {
        sid for sid, entry in index["skins"].items()
        if entry.get("status") == "ok" and sid in theme_ids
    }
    if done:
        print(f"lewati {len(done)} skin yang sudah ada")

    positions = 0
    unmatched = index["unmatched"]
    for _ in range(MAX_SWIPES):
        if time.time() - start > TIME_BUDGET_S:
            print("batas waktu tercapai", file=sys.stderr)
            break
        if len(done) >= len(names):
            break
        if not dev.focused():
            print("app hilang fokus, relaunch", file=sys.stderr)
            if not cap.relaunch():
                break
            continue
        nodes = dev.nodes()
        tiles_now = tiles(nodes)
        if not tiles_now:
            time.sleep(1)
            continue
        positions += 1
        # Satu tap per posisi: memilih skin membuat app menggulir carousel
        # (tile aktif), jadi koordinat dari dump sebelumnya tidak sah lagi.
        target = next(
            (
                t for t in sorted(tiles_now, key=lambda t: t["box"][0])
                if t["box"][0] >= 8 and t["box"][2] <= cap.width - 8
                and label_of(t) in by_label
                and by_label[label_of(t)] not in done
            ),
            None,
        )
        for tile in tiles_now:
            label = label_of(tile)
            if tile["box"][0] < 8 or tile["box"][2] > cap.width - 8:
                continue
            if label not in by_label and label not in other_labels:
                unmatched[label] = unmatched.get(label, 0) + 1
        if target is None:
            dev.swipe_left(carousel_y(tiles_now))
            time.sleep(0.8)
            continue
        sid = by_label[label_of(target)]
        raw = os.path.join(args.out, "_tiles_raw.png")
        tile_ok = dev.png(raw) is not None and crop(
            raw, os.path.join(tiles_dir, f"{sid}.png"), target["box"])
        if os.path.exists(raw):
            os.remove(raw)
        dev.tap(*center(target))
        time.sleep(2)
        skin_dir = os.path.join(args.out, sid)
        os.makedirs(skin_dir, exist_ok=True)
        editor = os.path.join(skin_dir, "editor.png")
        spot = canvas_viewport(dev.nodes(), cap.width)
        if spot is None:
            dev.back()
            time.sleep(1)
            status = "perlu cek manual"
        else:
            status = "ok" if (dev.focused() and cap.shot(editor)) \
                else "perlu cek manual"
        index["skins"][sid] = {
            "name": dict(names)[sid],
            "status": status,
            "editor": os.path.relpath(editor, ROOT) if status == "ok" else None,
            "tile": os.path.relpath(
                os.path.join(tiles_dir, f"{sid}.png"), ROOT) if tile_ok else None,
            "carousel_swipes": positions - 1,
            "canvas_rect": list(spot["box"]) if spot else None,
        }
        print(f"{sid}: {status} (posisi {positions})")
        save_json(index_path, index)
        if status != "ok":
            cap.relaunch()
            continue
        done.add(sid)

    for sid, name in names:
        index["skins"].setdefault(sid, {
            "name": name,
            "status": "belum tercapai",
            "editor": None,
            "tile": None,
            "carousel_swipes": None,
            "canvas_rect": None,
        })
    index["captured_at"] = now_iso()
    save_json(index_path, index)
    save_json(os.path.join(args.out, "unmatched.json"), unmatched)
    ok = sum(1 for s in index["skins"].values() if s["status"] == "ok")
    print(f"{ok}/{len(names)} skin tema ok, {len(unmatched)} label tak cocok "
          f"-> {args.out}")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
