#!/usr/bin/env python3
"""Capture referensi skin legacy (tanpa header/footer) dari app asli JemBooth.

Dua fase supaya tidak bolak-balik carousel:

  A. Masuk editor project (layout Overlap = `collage_overlap_2`), tab Bingkai,
     geser carousel sekali dari kiri ke kanan. Setiap tile target yang terlihat
     di-tap lalu `screencap` -> `ref_skins/<skin>/editor.png`. Strip carousel
     tiap posisi baru -> `ref_skins/panel_<n>.png`.
  B. Untuk tiap skin yang berhasil: Home -> crop thumbnail proyek yang dipakai
     -> `ref_skins/<skin>/home.png`, lalu balik ke editor untuk skin berikutnya.

`ref_skins/index.json` mencatat device, layout, file, dan status. Skin yang
tidak bisa dipilih (app crash / tile tak ketemu) ditulis
`"status": "tidak bisa dipulihkan"`.

    python3 tools/capture_ref_skins.py [--skins id1,id2] [--out ref_skins]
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
SKINS_JSON = os.path.join(ROOT, "assets", "templates", "skins.json")
PKG = "com.anggastudio.jembooth"
ACTIVITY = f"{PKG}/.MainActivity"
DEFAULT_SKINS = [
    "soft_dots",
    "notebook",
    "seoul_pastel",
    "film",
    "y2k_sparkle",
    "midnight_stars",
    "candy_stripe",
    "confetti_party",
    "cream_paper",
    "mint_garden",
    "halloween",
    "jack_o_lantern",
]
# Label tile di app asli tidak selalu sama dengan `name` di skins.json
# (versi Play 1.2.5: "Seoul Days" vs "Seoul Pastel", "Batik Kawung" vs
# "Kawung", "Garden Bloom" vs "Mint Garden"), jadi pencocokan memakai daftar
# alias ternormalisasi.
# Skin tema (`themes.json`) punya tile sendiri, jadi alias hanya boleh
# menyebut nama lain skin legacy yang sama — jangan pakai nama skin tema.
ALIASES = {
    "soft_dots": ["softdots"],
    "notebook": ["notebook"],
    "seoul_pastel": ["seoulpastel"],
    "film": ["film"],
    "y2k_sparkle": ["y2ksparkle"],
    "midnight_stars": ["midnightstars"],
    "candy_stripe": ["candystripe"],
    "confetti_party": ["confettiparty"],
    "cream_paper": ["creampaper"],
    "mint_garden": ["mintgarden"],
    "halloween": ["haunted", "halloween"],
    "jack_o_lantern": ["jackolantern", "jacko"],
}
PNG_MAGIC = b"\x89PNG\r\n\x1a\n"
BOUNDS_RE = re.compile(r"\[(-?\d+),(-?\d+)\]\[(-?\d+),(-?\d+)\]")
MAX_SWIPES = 80
# Layout referensi = layout proyek di app asli (Classic Strip, 600x1800).
# `collage_overlap_2` ("Overlap") tidak bisa dipilih: strip Layout berhenti di
# "Twin Eight", tile Pro tidak terbuka di build ini.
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
    try:
        from PIL import Image
    except ImportError:
        return False
    Image.open(src).crop(box).save(dst)
    return True


def canvas_viewport(nodes, width):
    """Rect kanvas di layar editor, dibaca dari aspect-nya.

    Flutter mengekspos kanvas sebagai satu node a11y berukuran tepat kanvas,
    jadi aspect desain memisahkannya dari panel, tile, dan header. Node ini
    juga satu-satunya cara memastikan layout proyek memang yang dimaksud
    (Classic Strip = 600x1800 punya aspect 0.33, bukan 0.8).
    """
    want = DESIGN[0] / DESIGN[1]
    best = None
    for n in nodes:
        x1, y1, x2, y2 = n["box"]
        w, h = x2 - x1, y2 - y1
        if h <= 0 or w < 0.3 * width or y1 < 100 or y2 > 960:
            continue
        if abs((w / h) / want - 1) > 0.06:
            continue
        if best is None or w * h > (best["box"][2] - best["box"][0]) * (
                best["box"][3] - best["box"][1]):
            best = n
    return best


def load_skin_names():
    with open(SKINS_JSON, encoding="utf-8") as f:
        data = json.load(f)
    skins = data["skins"] if isinstance(data, dict) else data
    return {s["id"]: s.get("name", s["id"]) for s in skins}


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
        tmp = os.path.join(self.out, "_raw.png")
        if self.dev.png(tmp) is None:
            return False
        os.rename(tmp, path)
        return True

    def set_layout(self):
        """Tab Layout -> tile `Overlap` (geser strip), lalu cek aspect kanvas.

        Strip layout ikut digeser: `Overlap` ada di kelompok collage, jauh di
        kanan daftar, dan tap pada tebakan posisi bisa mendarat di layout lain
        (menyebabkan capture referensi memakai layout yang salah).
        """
        tab = find(self.dev.nodes(), "Layout")
        if tab is None:
            return False
        self.dev.tap(*center(tab))
        time.sleep(2)
        for _ in range(40):
            nodes = self.dev.nodes()
            if canvas_viewport(nodes, self.width) is not None:
                return True
            # Label tile layout berbentuk "Duo, 2 foto" / "Overlap, 2 foto".
            tiles_now = [
                n
                for n in nodes
                if re.match(r"^[^,\n]+, \d+ foto$", n["desc"])
            ]
            target = next(
                (
                    n
                    for n in tiles_now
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
            if not tiles_now:
                time.sleep(1)
                continue
            y = int(sum((t["box"][1] + t["box"][3]) // 2 for t in tiles_now)
                    / len(tiles_now))
            self.dev.swipe_left(y)
            time.sleep(0.8)
        return False

    def open_project(self):
        """Home -> editor, catat judul proyek, tab Bingkai aktif."""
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

    def relaunch(self):
        self.dev.shell("am", "force-stop", PKG, timeout=60)
        time.sleep(1)
        self.dev.shell("am", "start", "-W", "-n", ACTIVITY, timeout=120)
        time.sleep(3)
        return self.open_project()

    def panel_shot(self, tiles_now, index):
        y1 = min(t["box"][1] for t in tiles_now) - 4
        y2 = max(t["box"][3] for t in tiles_now) + 4
        path = os.path.join(self.out, f"panel_{index}.png")
        raw = os.path.join(self.out, "_raw.png")
        if self.dev.png(raw) is None:
            return False
        ok = crop(raw, path, (0, max(0, y1), self.width, min(1080, y2)))
        if os.path.exists(raw):
            os.remove(raw)
        return ok


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--device", default=os.environ.get(
        "PREVIEW_DEVICE", "192.168.240.112:5555"))
    ap.add_argument("--out", default=os.path.join(ROOT, "ref_skins"))
    ap.add_argument("--skins", default=",".join(DEFAULT_SKINS))
    ap.add_argument("--project-label", default="Diedit")
    ap.add_argument("--merge", action="store_true",
                    help="pertahankan entri index.json yang sudah ada")
    args = ap.parse_args()

    names = load_skin_names()
    targets = [s for s in args.skins.split(",") if s]
    labels = {
        sid: {norm(x) for x in ALIASES.get(sid, [])} | {norm(names[sid])}
        for sid in targets
    }
    unknown = [s for s in targets if s not in names]
    if unknown:
        sys.exit(f"id skin tidak ada di skins.json: {unknown}")

    dev = Device(args.device)
    os.makedirs(args.out, exist_ok=True)
    cap = Capture(dev, args.out, args.project_label)
    index = {
        "device": args.device,
        "screen": list(dev.size()),
        "captured_at": now_iso(),
        "layout_id": LAYOUT_ID,
        "layout_label": LAYOUT_LABEL,
        "skins": {},
        "panels": [],
    }
    index_path = os.path.join(args.out, "index.json")
    if args.merge and os.path.exists(index_path):
        with open(index_path, encoding="utf-8") as f:
            old = json.load(f)
        index["skins"] = old.get("skins", {})
        index["panels"] = old.get("panels", [])
        index["project"] = old.get("project")

    if not cap.relaunch():
        print("gagal masuk editor/Bingkai", file=sys.stderr)
        return 1
    index["project"] = cap.project_title
    if not cap.set_layout():
        print("gagal memilih layout Overlap", file=sys.stderr)
        return 1
    viewport = canvas_viewport(dev.nodes(), cap.width)
    if viewport is None:
        print(f"kanvas {LAYOUT_LABEL} tidak terdeteksi", file=sys.stderr)
        return 1
    print(f"layout {LAYOUT_LABEL}, kanvas {viewport['box']}")
    bingkai = find(dev.nodes(), "Bingkai")
    if bingkai is not None:
        dev.tap(*center(bingkai))
        time.sleep(2)

    # --- Fase A: satu sapuan carousel, capture editor tiap skin target.
    found = {}
    already = {
        sid
        for sid, entry in index["skins"].items()
        if entry.get("status") == "ok" and sid in labels
    }
    if already:
        print(f"lewati {len(already)} skin yang sudah ada: {sorted(already)}")
    pending = {s: labels[s] for s in targets if s not in already}
    positions = 0
    for _ in range(MAX_SWIPES):
        if not pending:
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
        if cap.panel_shot(tiles_now, positions):
            index["panels"].append(f"panel_{positions}.png")
        for sid in list(pending):
            tile = next(
                (
                    t
                    for t in tiles_now
                    if label_of(t) in pending[sid]
                    and t["box"][0] >= 8
                    and t["box"][2] <= cap.width - 8
                ),
                None,
            )
            if tile is None:
                continue
            dev.tap(*center(tile))
            time.sleep(2)
            skin_dir = os.path.join(args.out, sid)
            os.makedirs(skin_dir, exist_ok=True)
            editor = os.path.join(skin_dir, "editor.png")
            # Rect kanvas dibaca tepat sebelum screencap: tinggi area editor
            # berubah mengikuti panel yang terbuka (Bingkai lebih pendek
            # daripada Layout), jadi hanya rect saat ini yang sah.
            viewport = canvas_viewport(dev.nodes(), cap.width)
            ok = dev.focused() and cap.shot(editor)
            found[sid] = {
                "swipes": positions - 1,
                "editor": os.path.relpath(editor, ROOT) if ok else None,
                "status": "ok" if ok else "tidak bisa dipulihkan",
                "home": None,
                "canvas_rect": list(viewport["box"]) if viewport else None,
            }
            print(f"{sid}: {found[sid]['status']} (posisi {positions})")
            pending.pop(sid)
            if not ok:
                cap.relaunch()
        dev.swipe_left(carousel_y(tiles_now))
        time.sleep(0.8)

    for sid in pending:
        found[sid] = {
            "swipes": None,
            "editor": None,
            "status": "tidak bisa dipulihkan",
            "home": None,
        }
        print(f"{sid}: tidak bisa dipulihkan (tile tak ketemu)")

    # --- Fase B: Home thumbnail tiap skin (proyek sama, skin dipilih ulang).
    for sid, entry in found.items():
        if entry["status"] != "ok":
            continue
        tile = find(dev.nodes(), "Kembali")
        if tile is None:
            continue
        dev.tap(*center(tile))
        time.sleep(2)
        home_nodes = dev.nodes()
        proj = cap.project_tile(home_nodes)
        if proj is None:
            continue
        raw = os.path.join(args.out, "_home_raw.png")
        if cap.shot(raw):
            dst = os.path.join(args.out, sid, "home.png")
            if crop(raw, dst, proj["box"]):
                entry["home"] = os.path.relpath(dst, ROOT)
            os.remove(raw)
        # balik ke editor untuk skin berikutnya
        if not cap.open_project():
            cap.relaunch()
            continue
        if entry["swipes"] is None:
            continue
        for _ in range(entry["swipes"]):
            dev.swipe_left(carousel_y(tiles(dev.nodes())))
            time.sleep(0.5)
        nodes = dev.nodes()
        target = next(
            (t for t in tiles(nodes) if label_of(t) in labels[sid]), None
        )
        if target is not None:
            dev.tap(*center(target))
            time.sleep(2)
        print(f"{sid}: home {entry['home']}")

    for sid, entry in found.items():
        index["skins"][sid] = {
            "name": names[sid],
            "status": entry["status"],
            "editor": entry["editor"],
            "home": entry["home"],
            "carousel_swipes": entry["swipes"],
            "canvas_rect": entry.get("canvas_rect"),
        }
    index["captured_at"] = now_iso()
    tmp = os.path.join(args.out, "index.json.tmp")
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(index, f, indent=2, ensure_ascii=False)
    os.replace(tmp, index_path)
    ok = sum(1 for s in index["skins"].values() if s["status"] == "ok")
    homes = sum(1 for s in index["skins"].values() if s["home"])
    print(f"{ok}/{len(index['skins'])} editor, {homes} home -> {args.out}")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
