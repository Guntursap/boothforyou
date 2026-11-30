#!/usr/bin/env python3
"""Offline parity audit: our computed slot geometry vs the original captures.

For every layout that has a `ref_thanksgiving/` capture this computes the
slot rects the app code would draw (mirroring `slot_geometry.dart` and
`slot_style.dart`) and measures the original's frames with the same edge
sampling `canvas_bbox.py` uses, then reports per-edge deltas in design
units.

Usage: parity_audit.py [--category polaroid] [--csv out.csv]
"""
import argparse
import json
import os
import statistics
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np  # noqa: E402
import canvas_bbox as cb  # noqa: E402

ROOT = cb.ROOT
SKIN_ID = "happy_thanksgiving"

# ref_thanksgiving filename -> layout id (from check_coverage.py)
REF_ALIAS = {
    "duo": "strip_duo_2", "bubble_duo": "strip_duo_round_2",
    "01_editor": "strip_classic_3", "tall_trio": "strip_portrait_3",
    "headline_strip": "strip_header_3", "bubble_strip": "strip_round_3",
    "wide_trio": "landscape_strip_3", "spotlight_strip": "strip_hero_3",
    "zigzag_trio": "strip_zigzag_3", "tilted_trio": "strip_tilt_3",
    "photo_booth": "strip_classic_4", "headline_four": "strip_header_4",
    "zigzag_four": "strip_zigzag_4", "five_strip": "strip_five_5",
    "twin_six": "strip_twin_6", "wide_four": "landscape_strip_4",
    "double_trio": "strip_double_6", "double_strip": "strip_double_8",
    "twin_eight": "strip_twin_8", "quad_card": "grid_quad_card_4",
    "sy_story": "story_bleed_1", "sgle_fullbleed_1": "single_bleed_1",
    "sgle_frame_1": "single_frame_1", "sgle_soft_1": "single_soft_1",
    "sgle_squareframe_1": "single_square_frame_1",
    "sgle_circle_1": "single_circle_1",
    "sgle_landscape_1": "single_landscape_1",
    "sgle_square_bleed_1": "single_square_bleed_1",
    "sgle_cover_1": "single_magazine_1", "sgle_tilted_1": "single_tilt_1",
    "sgle_gallerymat_1": "single_mat_1",
    "sgle_postcard_1": "single_postcard_1",
    "sgle_capsule_1": "single_capsule_1",
    "po_mini": "polaroid_mini_1", "po_mini_1": "polaroid_mini_1",
    "po_mini_pair": "polaroid_mini_2", "po_mini_v2": "polaroid_mini_1",
}
JUNK = ("00_launch", "all_layouts_picker", "r0", "r1", "r2", "r3", "r4",
        "r5", "r6", "r7", "r8", "r9", "rb", "bk", "cur", "hh", "ly", "nav",
        "nw", "pick", "sp", "sq", "tw", "wh", "g0", "m0", "m1", "m2", "m3",
        "m4", "m5", "m6", "m7", "m8", "clp", "page", "car", "end", "tail",
        "pos", "t2", "t3", "t4", "t5", "t6", "t7")


def load_json(rel):
    return json.load(open(os.path.join(ROOT, rel)))


def refs_by_layout():
    out = {}
    directory = os.path.join(ROOT, "ref_thanksgiving")
    for name in sorted(os.listdir(directory)):
        if not name.endswith(".png"):
            continue
        base = name[:-4]
        if base.startswith(JUNK):
            continue
        lid = REF_ALIAS.get(base, base)
        out.setdefault(lid, os.path.join(directory, name))
    return out


def our_slots(layout, skin):
    return cb.mapped_slots(layout, skin)


def measure_ref(path, layout, rects):
    """Per-slot boxes on the capture.

    Prefers boxes found on the image itself (`ref_frames`: cream rings, no
    layout rects involved) when their count equals the slot count and each
    one sits near its slot; otherwise falls back to rays started inside
    each mapped rect. The independent path matters because a rect-anchored
    search cannot correct a rect that is far off, and fitting against it is
    circular.
    """
    a = cb.load(path)
    design = (layout["canvas"]["width"], layout["canvas"]["height"])
    frame = cb.frame_rect(a, design, rects)
    x0, y0, x1, y1 = frame
    kx = design[0] / (x1 - x0 + 1)
    ky = design[1] / (y1 - y0 + 1)
    try:
        boxes = cb.ref_frames(a, frame, kx, ky)
    except SystemExit:
        boxes = []
    if len(boxes) == len(rects):
        out = []
        ok = True
        for box, mine in zip(boxes, rects):
            cx = (box[0] + box[2]) / 2
            cy = (box[1] + box[3]) / 2
            if not (mine[0] - 0.3 * design[0] <= cx <= mine[2] + 0.3 * design[0]
                    and mine[1] - 0.3 * design[1] <= cy <= mine[3] + 0.3 * design[1]):
                ok = False
                break
            out.append({
                "bbox": box,
                "pixels": 0,
                "thickness": round(min(
                    box[2] - box[0], box[3] - box[1]) * 0.0 + 0, 1),
            })
        if ok:
            return out
    sub = a[y0:y1 + 1, x0:x1 + 1]
    cream = np.abs(sub - cb.CREAM).max(axis=2) < cb.CREAM_TOL
    return [cb._frame_edges(cream, r, kx, ky) for r in rects]


def main(argv):
    ap = argparse.ArgumentParser()
    ap.add_argument("--category")
    ap.add_argument("--csv")
    ap.add_argument("--fit-y", action="store_true",
                    help="fit slot y/height with a damped model iteration")
    ap.add_argument("--fit-x", action="store_true",
                    help="fit only x/width (the mapping is the identity in x)")
    ap.add_argument("--fit-dry", action="store_true",
                    help="report the propose rect changes, write nothing")
    ap.add_argument("--rewrite", action="store_true",
                    help="fit templates.json slot rects to the measured refs")
    a = ap.parse_args(argv)
    templates = load_json("assets/templates/templates.json")["templates"]
    skin = [s for s in load_json("assets/templates/skins/themes.json")["skins"]
            if s["id"] == SKIN_ID][0]
    refs = refs_by_layout()
    rows = []
    for layout in templates:
        if a.category and layout.get("category") != a.category:
            continue
        path = refs.get(layout["id"])
        if not path:
            continue
        ours = our_slots(layout, skin)
        rects = [s["rect"] for s in ours]
        try:
            measured = measure_ref(path, layout, rects)
        except SystemExit:
            continue
        for i, (mine, ref) in enumerate(zip(ours, measured)):
            rect = mine["rect"]
            ok = ref is not None
            if ok:
                # A frame smaller than a fifth of the slot means the edge
                # sampler latched onto decor or the slot is off-canvas:
                # that is a measurement failure, not a geometry delta.
                box = ref["bbox"]
                ok = ((box[2] - box[0]) > 0.2 * (rect[2] - rect[0]) and
                      (box[3] - box[1]) > 0.2 * (rect[3] - rect[1]))
            if not ok:
                rows.append((layout["id"], layout["category"], i, None, None))
                continue
            d = [round(r - m, 1) for r, m in zip(ref["bbox"], mine["rect"])]
            thick = ref["thickness"] - mine["thickness"]
            rows.append((layout["id"], layout["category"], i, d, round(thick, 1)))

    ok = [r for r in rows if r[3]]
    bad = [r for r in rows if not r[3]]
    print(f"laid out {len({r[0] for r in rows})} layouts, "
          f"{len(rows)} slots, {len(ok)} measured, {len(bad)} unmeasurable")
    by_cat = {}
    for r in ok:
        by_cat.setdefault(r[1], []).append(r)
    print("\nper category (median |delta| in design units):")
    for cat, rs in sorted(by_cat.items()):
        vals = [[abs(v) for v in r[3]] + [abs(r[4])] for r in rs]
        med = [statistics.median([v[i] for v in vals]) for i in range(5)]
        print(f"  {cat:9s} slots {len(rs):3d}  "
              f"x0 {med[0]:6.1f} y0 {med[1]:6.1f} x1 {med[2]:6.1f} "
              f"y1 {med[3]:6.1f} thick {med[4]:5.1f}")
    for key, idx in (("x0", 0), ("y0", 1), ("x1", 2), ("y1", 3), ("thick", None)):
        vals = [abs(r[3][idx]) if idx is not None else abs(r[4]) for r in ok]
        pass5 = sum(1 for v in vals if v <= 5)
        print(f"  {key:6s} median {statistics.median(vals):5.1f}  "
              f"p90 {statistics.quantiles(vals, n=10)[-1]:5.1f}  "
              f"<=5: {pass5}/{len(vals)}")
    worst = sorted(ok, key=lambda r: -max(abs(v) for v in r[3]))[:15]
    print("\nworst edges:")
    for lid, cat, i, d, th in worst:
        print(f"  {lid:22s} slot{i} d={d} thick={th}")
    if a.fit_y:
        fit_y(templates, skin, refs, dry=a.fit_dry)
    if a.fit_dry or a.rewrite or a.fit_x:
        if not a.fit_y:
            fit_slots(templates, skin, refs, dry=a.fit_dry, x_only=a.fit_x)
    if a.rewrite:
        fit_slots(templates, skin, refs)
    if a.csv:
        with open(a.csv, "w") as f:
            f.write("layout,category,slot,dx0,dy0,dx1,dy1,dthick\n")
            for lid, cat, i, d, th in rows:
                cells = [lid, cat, str(i)]
                cells += ["" if d is None else str(v) for v in (d or [])]
                cells.append("" if th is None else str(th))
                f.write(",".join(cells) + "\n")
        print(f"\nwrote {a.csv}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
