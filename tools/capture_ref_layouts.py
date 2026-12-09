#!/usr/bin/env python3
"""Capture referensi skin legacy per layout dari app asli JemBooth.

`ref_skins/` hanya punya satu layout (`strip_classic_3`), jadi cacat stiker/
caption yang "hanya di beberapa layout" tidak bisa dipetakan. Tool ini
menyapu carousel frame untuk beberapa layout sekaligus:

  1. editor terbuka -> tab Layout -> tap tile `<nama tile app>, <n> foto`,
  2. verifikasi kanvas lewat aspect design layout itu,
  3. tab Bingkai -> mundur ke tile pertama -> satu tile per dump (tile aktif
     menggulir carousel) -> tap skin target -> `screencap`,
  4. tulis `ref_layouts/<layout>/<skin>.png` + `ref_layouts/index.json`.

Tile skin dicocokkan lewat `norm(name)` dari `assets/templates/skins.json`;
label yang tidak cocok dicatat `belum tercapai`, tidak ditebak.

    python3 tools/capture_ref_layouts.py --out ref_layouts \
        --skins seoul_pastel,jack_o_lantern \
        --layouts "strip_classic_3:Classic Strip,strip_duo_2:Duo"
"""

import argparse
import json
import os
import re
import sys
import time
from datetime import datetime, timezone

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from capture_ref_themes import (  # noqa: E402
    Device,
    carousel_y,
    center,
    find,
    norm,
    save_json,
    tiles,
)

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TEMPLATES = os.path.join(ROOT, "assets", "templates", "templates.json")
SKINS_JSON = os.path.join(ROOT, "assets", "templates", "skins.json")
THEMES_JSON = os.path.join(ROOT, "assets", "templates", "skins", "themes.json")
MAX_SWIPES = 160


def now_iso():
    return datetime.now(timezone.utc).isoformat(timespec="seconds")


def load_json(path):
    with open(path, encoding="utf-8") as f:
        return json.load(f)


def load_designs():
    data = load_json(TEMPLATES)
    return {
        t["id"]: (float(t["canvas"]["width"]), float(t["canvas"]["height"]))
        for t in data["templates"]
    }


def load_skin_names():
    data = load_json(SKINS_JSON)
    skins = data["skins"] if isinstance(data, dict) else data
    return {s["id"]: s.get("name", s["id"]) for s in skins}


def load_theme_names():
    """id+name skin tema; capturer dipakai juga untuk skin tema."""
    data = load_json(THEMES_JSON)
    skins = data["skins"] if isinstance(data, dict) else data
    return {s["id"]: s.get("name", s["id"]) for s in skins}


def canvas_viewport(nodes, width, design, *, min_frac=0.3):
    """Rect kanvas di layar editor, dibaca dari aspect `design`.

    Thumbnail skin di carousel bawah punya aspect yang sama dengan kanvas
    (mis. `story_tilt_3` 72x131 = 1080x1920), jadi tanpa dua penjaga ini
    `--layouts` story merekam tile carousel, bukan kanvas editor:
    node kanvas selalu `content-desc` kosong, dan lebarnya tidak pernah
    di bawah seperempat layar walau `min_frac` layout lebar 0,15.
    """
    want = design[0] / design[1]
    floor = max(min_frac * width, 0.25 * width)
    best = None
    for n in nodes:
        if n["desc"]:
            continue
        x1, y1, x2, y2 = n["box"]
        w, h = x2 - x1, y2 - y1
        if h <= 0 or w < floor or y1 < 100 or y2 > 760:
            continue
        if abs((w / h) / want - 1) > 0.06:
            continue
        # Wrapper editor bisa punya aspect sama tapi lebih besar; kanvas
        # aslinya yang terkecil di atas lebar minimum.
        if best is None or w * h < (best["box"][2] - best["box"][0]) * (
                best["box"][3] - best["box"][1]):
            best = n
    return best


def layout_tiles(nodes):
    """Tile pilihan layout: content-desc `<nama>, <n> foto`."""
    return [n for n in nodes if re.match(r"^[^,\n]+, \d+ foto$", n["desc"])]


def sheet_tiles(nodes):
    """Tile sheet `Semua tata letak`: `<nama>[\nPRO]\n<nama>\n<n> foto`."""
    return [n for n in nodes if re.search(r"\n\d+ foto$", n["desc"])]


def match_skin(label, by_label):
    """norm(tile) -> id; fallback sufiks/terkandung bila hasilnya tunggal."""
    keys = norm(label)
    if keys in by_label:
        return by_label[keys]
    hits = [sid for key, sid in by_label.items() if keys.endswith(key)]
    if len(hits) == 1:
        return hits[0]
    hits = [sid for key, sid in by_label.items() if key in keys]
    return hits[0] if len(hits) == 1 else None


class Capture:
    def nodes(self):
        """Dump a11y dengan retry: uiautomator sesekali balik kosong."""
        last = []
        for _ in range(4):
            last = self.dev.nodes()
            if last:
                return last
            time.sleep(0.6)
        return last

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

    def open_project(self):
        """Home -> editor, tab Bingkai aktif."""
        if find(self.nodes(), "Bingkai") is None:
            nodes = self.nodes()
            proj = self.project_tile(nodes)
            if proj is None:
                return False
            if not self.project_title:
                self.project_title = proj["desc"].split("\n")[0]
            # Tap di thumbnail (kiri kartu); pusat kartu jatuh di area kosong.
            x1, y1, x2, y2 = proj["box"]
            self.dev.tap(x1 + (x2 - x1) * 0.25, y1 + (y2 - y1) * 0.55)
            time.sleep(3)
        tab = find(self.nodes(), "Bingkai")
        if tab is None:
            return False
        self.dev.tap(*center(tab))
        time.sleep(2)
        return True

    def relaunch(self):
        from capture_ref_themes import ACTIVITY, PKG

        self.dev.shell("am", "force-stop", PKG, timeout=60)
        time.sleep(1)
        self.dev.shell("am", "start", "-W", "-n", ACTIVITY, timeout=120)
        time.sleep(3)
        return self.open_project()

    def rewind(self):
        """Geser carousel balik ke tile pertama (label kiri berhenti berubah)."""
        last = None
        for _ in range(40):
            nodes = self.nodes()
            tiles_now = tiles(nodes)
            if not tiles_now:
                return False
            first = min(tiles_now, key=lambda t: t["box"][0])
            if norm(first["desc"].split("\n")[0]) == last:
                return True
            last = norm(first["desc"].split("\n")[0])
            self.dev.swipe_right(carousel_y(tiles_now))
            time.sleep(0.8)
        return True

    CHIPS = ("Semua", "Grid", "Strip", "Tunggal", "Polaroid", "Kolase")

    def set_layout_sheet(self, label):
        """Layout di luar baris tab: sheet `Semua tata letak`.

        Grid `Semua` memuat seluruh 100+ layout; chip kategori hanya
        menyaring dan menambah langkah gagal, jadi tidak dipakai.
        """
        node = find(self.nodes(), "Semua tata letak")
        if node is None and find(self.nodes(), "Pilih layout") is None:
            for _ in range(40):
                node = find(self.nodes(), "Semua tata letak")
                if node is not None:
                    break
                rows = layout_tiles(self.nodes())
                if not rows:
                    time.sleep(1)
                    continue
                y = int(sum((t["box"][1] + t["box"][3]) // 2 for t in rows)
                        / len(rows))
                self.dev.swipe_left(y)
                time.sleep(0.9)
        if node is None and find(self.nodes(), "Pilih layout") is None:
            return False
        if node is not None:
            self.dev.tap(*center(node))
            time.sleep(2)
        chip = find(self.nodes(), "Semua")
        if chip is not None:
            self.dev.tap(*center(chip))
            time.sleep(1.5)
        # Grid bisa terbuka di posisi gulir mana pun: ke atas dulu.
        for _ in range(10):
            self.dev.shell("input", "swipe", "240", "300", "240", "900", "250")
            time.sleep(0.4)
        # Grid memuat ~8 tile per layar: gulir sampai label ketemu.
        for _ in range(30):
            rows = sheet_tiles(self.nodes())
            target = next(
                (n for n in rows
                 if n["desc"].split("\n")[0].strip() == label
                 and n["box"][3] <= self.dev.size()[1] - 20),
                None,
            )
            if target is not None:
                self.dev.tap(*center(target))
                time.sleep(3)
                return True
            if not rows:
                break
            self.dev.shell("input", "swipe", "240", "800", "240", "300", "400")
            time.sleep(0.6)
        return False

    def set_layout(self, label, design, min_frac=0.3):
        """Tab Layout -> tile `<label>, <n> foto`, sampai kanvas sesuai design."""
        tab = find(self.nodes(), "Layout")
        if tab is None:
            # Sheet `Semua tata letak` masih terbuka dari layout sebelumnya:
            # tab Layout tidak ada di sheet. Tutup dulu, lalu jalur normal.
            for _ in range(3):
                if find(self.nodes(), "Pilih layout") is None:
                    break
                self.dev.back()
                time.sleep(1.5)
            tab = find(self.nodes(), "Layout")
            if tab is None:
                return None
        self.dev.tap(*center(tab))
        time.sleep(2)
        for _ in range(30):
            nodes = self.nodes()
            viewport = canvas_viewport(nodes, self.width, design)
            rows = layout_tiles(nodes)
            target = next(
                (
                    n for n in rows
                    if n["desc"].split(",")[0].strip() == label
                    and n["box"][0] >= 8
                    and n["box"][2] <= self.width - 8
                ),
                None,
            )
            if target is not None:
                self.dev.tap(*center(target))
                time.sleep(3)
                # Kanvas bisa di luar viewport (story/grid tinggi): gulir
                # editor ke bawah lalu ke atas, ukur ulang setiap kali.
                spot = canvas_viewport(
                    self.nodes(), self.width, design, min_frac=min_frac)
                if spot is None or spot["box"][3] - spot["box"][1] < 150:
                    for _ in range(5):
                        self.dev.swipe_left(500)
                        time.sleep(0.6)
                    spot = canvas_viewport(
                        self.nodes(), self.width, design, min_frac=min_frac)
                if spot is None:
                    for _ in range(5):
                        self.dev.swipe_right(500)
                        time.sleep(0.6)
                    spot = canvas_viewport(
                        self.nodes(), self.width, design, min_frac=min_frac)
                return spot
            if not rows:
                time.sleep(1)
                continue
            y = int(sum((t["box"][1] + t["box"][3]) // 2 for t in rows)
                    / len(rows))
            self.dev.swipe_left(y)
            time.sleep(0.8)
        if self.set_layout_sheet(label):
            return canvas_viewport(
                self.nodes(), self.width, design, min_frac=min_frac)
        return None

    def sweep_skins(self, design, by_label, done, index, layout_id, out,
                    reset=None, min_frac=0.3):
        """Satu tile per dump; tile aktif menggulir carousel setelah tap."""
        tab = find(self.nodes(), "Bingkai")
        if tab is None:
            return
        self.dev.tap(*center(tab))
        time.sleep(2)
        self.rewind()
        if reset:
            # Tile skin yang sudah aktif di proyek tidak muncul di carousel
            # tab lain; tap tab kategori mengembalikan posisi awal.
            node = find(self.nodes(), reset)
            if node is not None:
                self.dev.tap(*center(node))
                time.sleep(2)
        for _ in range(MAX_SWIPES):
            if len(done) >= len(by_label):
                break
            if not self.dev.focused():
                if not self.relaunch():
                    break
                continue
            nodes = self.nodes()
            tiles_now = tiles(nodes)
            if not tiles_now:
                time.sleep(1)
                continue
            target = None
            for t in sorted(tiles_now, key=lambda t: t["box"][0]):
                if t["box"][0] < 8 or t["box"][2] > self.width - 8:
                    continue
                sid = match_skin(t["desc"].split("\n")[0], by_label)
                if sid and sid not in done:
                    target = (t, sid)
                    break
            if target is None:
                self.dev.swipe_left(carousel_y(tiles_now))
                time.sleep(0.8)
                continue
            tile, sid = target
            self.dev.tap(*center(tile))
            time.sleep(2)
            spot = canvas_viewport(
                self.nodes(), self.width, design, min_frac=min_frac)
            path = os.path.join(out, layout_id, f"{sid}.png")
            ok = spot is not None and self.dev.focused() and self.shot(path)
            index[layout_id]["skins"][sid] = {
                "path": os.path.relpath(path, ROOT) if ok else None,
                "status": "ok" if ok else "belum tercapai",
                "canvas_rect": list(spot["box"]) if spot else None,
            }
            print(f"{layout_id}/{sid}: {index[layout_id]['skins'][sid]['status']}")
            save_json(os.path.join(out, "index.json"), index)
            if ok:
                done.add(sid)
            else:
                self.relaunch()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--device", default=os.environ.get(
        "PREVIEW_DEVICE", "192.168.240.112:5555"))
    ap.add_argument("--out", default=os.path.join(ROOT, "ref_layouts"))
    ap.add_argument("--project-label", default="Diedit")
    ap.add_argument("--no-relaunch", action="store_true",
                    help="pakai editor yang sedang terbuka (jangan force-stop)")
    ap.add_argument("--only-missing", action="store_true",
                    help="skip pasangan yang sudah ok di index.json")
    ap.add_argument("--skins", required=True,
                    help="id di skins.json, dipisah koma")
    ap.add_argument("--layouts", required=True,
                    help='`id_json:nama tile app` dipisah koma, '
                         'mis. "strip_classic_3:Classic Strip,strip_duo_2:Duo"')
    args = ap.parse_args()

    designs = load_designs()
    legacy = load_skin_names()
    themes = load_theme_names()
    names = {**legacy, **themes}
    only = [s for s in args.skins.split(",") if s]
    unknown = [s for s in only if s not in names]
    if unknown:
        sys.exit(f"id tidak ada di skins.json/themes.json: {unknown}")
    in_theme = [s for s in only if s in themes]
    in_legacy = [s for s in only if s in legacy]
    if in_theme and in_legacy:
        sys.exit("satu run hanya untuk legacy atau tema")
    skintype = "theme" if in_theme else "legacy"
    by_label = {norm(names[sid]): sid for sid in only}
    layouts = []
    for spec in args.layouts.split(","):
        spec = spec.strip()
        if not spec:
            continue
        layout_id, _, label = spec.partition(":")
        if layout_id not in designs:
            sys.exit(f"layout tidak ada di templates.json: {layout_id}")
        if not label:
            sys.exit(f"nama tile app kosong untuk {layout_id}")
        layouts.append((layout_id, label))

    dev = Device(args.device)
    # Design lebar >900 (grid/landscape) di layar 1280: kanvas 1080-wide,
    # turunkan ambang viewport agar terdeteksi.
    min_frac = 0.15 if max(designs[lid][0] for lid, _ in layouts) > 900 else 0.3
    os.makedirs(args.out, exist_ok=True)
    index_path = os.path.join(args.out, "index.json")
    index = load_json(index_path) if os.path.exists(index_path) else {}
    cap = Capture(dev, args.out, args.project_label)
    entered = cap.open_project() if args.no_relaunch else cap.relaunch()
    if not entered:
        print("gagal masuk editor/Bingkai", file=sys.stderr)
        return 1
    for layout_id, label in layouts:
        if args.only_missing and all(
                index.get(layout_id, {}).get("skins", {}).get(sid, {}).get(
                    "status") == "ok" for sid in only):
            print(f"{layout_id}: semua ok, skip")
            continue
        design = designs[layout_id]
        spot = cap.set_layout(label, design, min_frac=min_frac)
        os.makedirs(os.path.join(args.out, layout_id), exist_ok=True)
        index.setdefault(layout_id, {
            "tile": label,
            "canvas_rect": None,
            "skins": {},
        })
        index[layout_id]["tile"] = label
        if spot is None:
            print(f"layout {label} tidak terdeteksi", file=sys.stderr)
            index[layout_id]["canvas_rect"] = None
            for sid in only:
                index[layout_id]["skins"].setdefault(sid, {
                    "path": None, "status": "belum tercapai",
                    "canvas_rect": None})
            save_json(index_path, index)
            continue
        index[layout_id]["canvas_rect"] = list(spot["box"])
        print(f"layout {label}, kanvas {spot['box']}")
        done = {
            sid for sid, e in index[layout_id]["skins"].items()
            if e.get("status") == "ok" and sid in by_label.values()
        }
        if len(done) < len(only):
            cap.sweep_skins(
                design, by_label, done, index, layout_id, args.out,
                reset="Plastik" if skintype == "theme" else None,
                min_frac=min_frac)
        for sid in only:
            index[layout_id]["skins"].setdefault(sid, {
                "path": None, "status": "belum tercapai", "canvas_rect": None})
        # Rect level atas diambil dari capture Bingkai: di tab Layout node
        # a11y yang terdeteksi adalah wrapper editor (198x593), bukan kanvas.
        rects = [s["canvas_rect"] for s in index[layout_id]["skins"].values()
                 if s.get("canvas_rect")]
        if rects:
            index[layout_id]["canvas_rect"] = rects[0]
        save_json(index_path, index)

    ok = sum(
        1 for entry in index.values() for s in entry.get("skins", {}).values()
        if s.get("status") == "ok"
    )
    print(f"{ok} capture ok, {len(layouts)} layout, {len(only)} skin "
          f"-> {args.out}")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
