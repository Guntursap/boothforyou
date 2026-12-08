#!/usr/bin/env python3
"""Ukur posisi/ukuran/jumlah stiker di capture referensi per layout.

Read-only: tidak mengubah `ref_layouts/`, layout, atau skin. Keluaran satu
file JSON (`tools/ref_sticker_measure.json`) yang jadi sumber tabel
rancangan `stickerSlots`.

    python3 tools/measure_ref_stickers.py [--ref ref_layouts] \
        [--out tools/ref_sticker_measure.json]

Mask/blob/rect memakai ulang helper `legacy_layout_audit.py` (tidak
diduplikasi): `sticker_mask`, `blobs`, `crop_canvas`, `canvas_box`,
`load_index`, plus `base.load_templates` / `base.load_skins` dari
`legacy_skin_audit`.

Aturan ukur (keputusan Guntur):
  1. blob ukuran > 200 unit design dibuang (artefak mask pola/gutter),
  2. blob skin `mega_mendung_legacy` tidak ikut clustering (pola batik
     menghasilkan puluhan blob palsu per layout),
  3. cluster = sel fraksi 0.1x0.1 yang menampung >= 2 blob dari >= 2 skin,
  4. `n_formula` hanya pembanding, bukan jumlah slot.

Batas ukur: stiker putih (`cloud`, `sparkle`, flower) di kanvas putih tidak
terdeteksi `sticker_mask` karena putih = warna background, jadi jumlah blob
skin itu bisa kurang; angka tidak dikoreksi manual.
"""

import argparse
import json
import os
import sys
from datetime import datetime, timezone

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import legacy_layout_audit as audit  # noqa: E402
import legacy_skin_audit as base  # noqa: E402

ROOT = base.ROOT
# 10 skin legacy berstiker; skin tema tidak punya stiker.
STICKER_SKINS = [
    "seoul_pastel",
    "cherry_picnic_legacy",
    "y2k_sparkle",
    "midnight_stars",
    "confetti_party",
    "mint_garden",
    "halloween",
    "kawung_legacy",
    "mega_mendung_legacy",
    "jack_o_lantern",
]
# Mask pola batik menelan puluhan blob palsu; bukan stiker.
NO_CLUSTER_SKINS = {"mega_mendung_legacy"}
HUGE_UNITS = 200.0
QUANT = 0.1
MIN_BLOBS = 2
MIN_SKINS = 2


def blob_records(mask, px, k):
    """Blob mask sebagai dict design unit + warna mean."""
    h, w = mask.shape
    out = []
    for n, x0, y0, x1, y1 in audit.blobs(mask):
        sub = mask[y0:y1 + 1, x0:x1 + 1]
        ys, xs = np.nonzero(sub)
        if not len(xs):
            continue
        cx = (x0 + float(xs.mean())) * k
        cy = (y0 + float(ys.mean())) * k
        color = px[y0:y1 + 1, x0:x1 + 1][sub]
        out.append({
            "area_px": int(n),
            "cx": round(cx, 1),
            "cy": round(cy, 1),
            "size": round(max(x1 - x0, y1 - y0) * k, 1),
            "color": [int(v) for v in np.round(color.mean(axis=0))],
        })
    return out


def keep_clear_rect(layout):
    """Zona keepClear render: rect caption di-inflate 0.4 * min(w, h)."""
    cap = layout.get("caption")
    if not cap:
        return None
    unit = 0.4 * min(layout["canvas"]["width"], layout["canvas"]["height"])
    return [
        round(cap["x"] - unit, 1),
        round(cap["y"] - unit, 1),
        round(cap["x"] + cap["width"] + unit, 1),
        round(cap["y"] + cap["height"] + unit, 1),
    ]


def in_rect(fx, fy, design, rect):
    if rect is None:
        return False
    x, y = fx * design[0], fy * design[1]
    return rect[0] <= x <= rect[2] and rect[1] <= y <= rect[3]


def quant(f):
    return int(np.floor(f / QUANT))


def formula_count(skin):
    st = skin.get("stickers") or {}
    mx = int(st.get("max") or 8)
    density = float(st.get("density") or 1.0)
    return min(mx, 4 + round(density * 3))


def measure_layout(layout, entry, skins):
    design = (float(layout["canvas"]["width"]),
              float(layout["canvas"]["height"]))
    slots = layout.get("slots") or []
    caption = layout.get("caption")
    layers = layout.get("layers") or []
    per_skin, dropped, formulas = {}, {"huge": 0, "mega_mendung": 0}, {}
    kept = []
    for sid, sentry in sorted((entry.get("skins") or {}).items()):
        if sid not in STICKER_SKINS or sentry.get("status") != "ok":
            continue
        skin = skins.get(sid)
        if skin is None or not (skin.get("stickers") or {}).get("items"):
            continue
        formulas[sid] = formula_count(skin)
        box = audit.canvas_box(sentry["canvas_rect"], design)
        px, k = audit.crop_canvas(os.path.join(ROOT, sentry["path"]),
                                  design, box)
        mask = audit.sticker_mask(px, k, skin, slots, caption, layers)
        recs = []
        for r in blob_records(mask, px, k):
            if r["size"] > HUGE_UNITS:
                dropped["huge"] += 1
                continue
            r["skin"] = sid
            r["fx"] = round(r["cx"] / design[0], 3)
            r["fy"] = round(r["cy"] / design[1], 3)
            recs.append(r)
        if sid in NO_CLUSTER_SKINS:
            dropped["mega_mendung"] += len(recs)
            per_skin[sid] = {"n": 0, "n_kept": len(recs), "excluded": True}
            continue
        per_skin[sid] = {"n": len(recs)}
        kept.extend(recs)

    cells = {}
    for r in kept:
        cells.setdefault((quant(r["fx"]), quant(r["fy"])), []).append(r)
    rect = keep_clear_rect(layout)
    occupied = {
        cell for cell, blobs_in in cells.items()
        if len(blobs_in) >= MIN_BLOBS
        and len({b["skin"] for b in blobs_in}) >= MIN_SKINS
    }
    # Sel yang bersambung (4-terhubung) adalah satu anchor: blob tepi kiri
    # menyambung vertikal, jadi per-sel terlalu pecah.
    anchors, seen = [], set()
    for start in sorted(occupied):
        if start in seen:
            continue
        stack, group = [start], []
        seen.add(start)
        while stack:
            cx, cy = stack.pop()
            group.append((cx, cy))
            for nb in ((cx + 1, cy), (cx - 1, cy), (cx, cy + 1),
                       (cx, cy - 1)):
                if nb in occupied and nb not in seen:
                    seen.add(nb)
                    stack.append(nb)
        blobs_in = [b for cell in group for b in cells[cell]]
        fx = round(float(np.median([b["fx"] for b in blobs_in])), 3)
        fy = round(float(np.median([b["fy"] for b in blobs_in])), 3)
        size = round(float(np.median([b["size"] for b in blobs_in])), 1)
        anchors.append({
            "cells": sorted(group),
            "fx": fx,
            "fy": fy,
            "cx": round(fx * design[0], 1),
            "cy": round(fy * design[1], 1),
            "size": size,
            "size_frac": round(size / min(design), 3),
            "n": len(blobs_in),
            "skins": sorted({b["skin"] for b in blobs_in}),
            "keep_clear": in_rect(fx, fy, design, rect),
        })
    anchors.sort(key=lambda a: (-a["n"], a["fy"]))
    counts = [v["n"] for v in per_skin.values() if not v.get("excluded")]
    edge = [a for a in anchors if a["fx"] < 0.15 or a["fx"] > 0.85]
    pattern = "none"
    if anchors:
        pattern = ("edge" if len(edge) == len(anchors)
                   else "spread" if not edge else "mixed")
    return {
        "tile": entry.get("tile"),
        "design": [int(design[0]), int(design[1])],
        "n_visible": {
            "per_skin": per_skin,
            "median": float(np.median(counts)) if counts else None,
            "min": min(counts) if counts else None,
            "max": max(counts) if counts else None,
        },
        "n_formula": formulas,
        "anchors": anchors,
        "pattern": pattern,
        "keep_clear": {"rect": rect, "slots_within": [
            i for i, a in enumerate(anchors) if a["keep_clear"]]},
        "dropped": dropped,
        "blobs": kept,
    }


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--ref", default=os.path.join(ROOT, "ref_layouts"))
    ap.add_argument("--out",
                    default=os.path.join(ROOT, "tools",
                                         "ref_sticker_measure.json"))
    ap.add_argument("--layouts", default="")
    args = ap.parse_args()

    templates = base.load_templates()
    skins = base.load_skins()
    index = audit.load_index(args.ref)
    only = {s for s in args.layouts.split(",") if s}
    out = {
        "generated": datetime.now(timezone.utc).isoformat(timespec="seconds"),
        "ref": os.path.relpath(args.ref, ROOT),
        "skins": STICKER_SKINS,
        "layouts": {},
    }
    for layout_id, entry in index.items():
        if only and layout_id not in only:
            continue
        layout = templates.get(layout_id)
        if layout is None:
            print(f"{layout_id}: tidak ada di templates.json", file=sys.stderr)
            continue
        res = measure_layout(layout, entry, skins)
        out["layouts"][layout_id] = res
        nv = res["n_visible"]
        print(f"{layout_id:22s} n_visible median {nv['median']} "
              f"({nv['min']}..{nv['max']}) anchor {len(res['anchors'])} "
              f"pola {res['pattern']} huge {res['dropped']['huge']} "
              f"mega {res['dropped']['mega_mendung']}")
    with open(args.out, "w", encoding="utf-8") as f:
        json.dump(out, f, indent=2, ensure_ascii=False)
    print(f"json -> {os.path.relpath(args.out, ROOT)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
