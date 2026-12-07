#!/usr/bin/env python3
"""Tulis `stickerSlots` tiap layout dari hasil ukur `ref_sticker_measure.json`.

Aturan slot (§18.4, keputusan Guntur): posisi = centroid median anchor,
jumlah = jumlah anchor terisi yang TIDAK kena keepClear, ukuran = median
ukuran blob anchor / `min(canvasW, canvasH)`, rotasi 0. Layout tanpa anchor
atau yang semua anchor-nya kena keepClear tidak ditulis (tetap jalur lama).

    python3 tools/write_sticker_slots.py            # tulis
    python3 tools/write_sticker_slots.py --check    # laporkan saja

Idempoten: jalankan dua kali, file tidak berubah.
"""

import argparse
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MEASURE = os.path.join(ROOT, "tools", "ref_sticker_measure.json")
TEMPLATES = os.path.join(ROOT, "assets", "templates", "templates.json")


def slots_for(layout, entry):
    """Slot layout dari anchor terukur, atau None kalau tidak boleh ditulis.

    `size_frac` di JSON ukur sudah `size / min(canvasW, canvasH)`; dipakai
    supaya turunan pilot §18.5 dan 92 layout sisanya identik.
    """
    non_kc = [a for a in entry["anchors"] if not a["keep_clear"]]
    if not non_kc:
        return None
    return [
        {
            "x": round(a["fx"], 2),
            "y": round(a["fy"], 2),
            "size": round(a["size_frac"], 2),
            "rotation": 0,
        }
        for a in non_kc
    ]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--check", action="store_true",
                    help="hanya laporkan, jangan tulis file")
    args = ap.parse_args()

    meas = json.load(open(MEASURE, encoding="utf-8"))["layouts"]
    with open(TEMPLATES, encoding="utf-8") as f:
        data = json.load(f)

    written, skipped = [], []
    for layout in data["templates"]:
        entry = meas.get(layout["id"])
        if entry is None:
            continue
        slots = slots_for(layout, entry)
        if slots is None:
            skipped.append(layout["id"])
            continue
        layout.pop("stickerSlots", None)
        layout["stickerSlots"] = slots
        written.append((layout["id"], layout["category"], len(slots)))

    n_slots = sum(n for _, _, n in written)
    print(f"{len(written)} layout, {n_slots} slot, {len(skipped)} dilewati")
    for lid in skipped:
        print(f"  lewati {lid}")
    if not args.check:
        with open(TEMPLATES, "w", encoding="utf-8") as f:
            f.write(json.dumps(data, indent=1, ensure_ascii=False) + "\n")
        print(f"ditulis -> {os.path.relpath(TEMPLATES, ROOT)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
