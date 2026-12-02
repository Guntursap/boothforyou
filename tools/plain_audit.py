#!/usr/bin/env python3
"""Audit plain-skin captures against the original app's plain captures.

For every layout that has both `preview/plain/<id>.png` (ours) and
`ref_plain/layouts/<id>.png` (original), measure each authored plain slot
with the span method: scan a row through the slot centre (the run of grey
ink containing the centre gives x0/x1) and a column (y0/y1).  Ink is the
empty-slot fill #F2F2F2, the plus mark #BDBDBD, and the darker overlap core
the original app paints where the two plus bars cross (#939393); without
that core the centre of the plus would split the run exactly at the centre
pixel.  1-2 px antialias gaps between those tones are joined.

Every capture is scaled by its own card bbox (white card / grey slots on the
near-black page), so no template matching or cross-image alignment happens.
Corner radius is read from the exact fill colour; the first fill column of
each corner row is offset by a 1-3 px antialias baseline, so that baseline
(a square corner's constant inset) is subtracted before the circular fit.

Usage:
  plain_audit.py [--csv PATH] [--layout ID ...] [--ours DIR] [--ref DIR]
                 [--quiet]
"""

import argparse
import csv
import json
import math
import os
import sys

import numpy as np
from PIL import Image

TOOLS_DIR = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TOOLS_DIR)
sys.path.insert(0, TOOLS_DIR)
import canvas_bbox as cb  # noqa: E402

FILL = np.array([242, 242, 242])          # plain empty-slot fill
PLUS = np.array([189, 189, 189])          # plain plus mark
PLUS_CORE = np.array([147, 147, 147])     # overlap of the plus's two bars
FILL_TOL = 8
PLUS_TOL = 16
CORE_TOL = 12
BRIDGE_PX = 2                             # antialias gaps inside the plus
RADIUS_FACTOR = 0.066                     # slot_style's plain default radius
APPROXIMATE = {"collage_pile_3"}          # 2 of 3 plus marks visible in ref
# The reference capture fuses these layouts' slots into one connected fill
# component (measured: 1-2 components for 2-5 slots), so a span through one
# slot crosses its neighbour and per-slot boxes are not measurable. Their
# group extents are compared separately where possible; see the plan doc.
MERGED_SPAN = {
    "collage_overlap_2", "collage_scatter_4", "collage_scatter_5",
    "collage_venn_3",
}
LIMITED = APPROXIMATE | MERGED_SPAN

# Verdict for layouts whose slots merge: compare the whole slot-area mask.
IOU_MIN = 0.97

_CARD_CACHE = {}
_MEASURE_CACHE = {}


def _stat_key(path):
    st = os.stat(path)
    return (os.path.realpath(path), st.st_mtime_ns, st.st_size)


def _modal_rgb(arr):
    """Most common RGB triple of an HxWx3 array."""
    a = arr.reshape(-1, 3).astype(np.int32)
    packed = (a[:, 0] << 16) | (a[:, 1] << 8) | a[:, 2]
    vals, counts = np.unique(packed, return_counts=True)
    p = int(vals[int(counts.argmax())])
    return ((p >> 16) & 255, (p >> 8) & 255, p & 255)


def _joined_runs(mask, bridge=BRIDGE_PX):
    out = []
    for r in cb.runs_of(mask):
        if out and r[0] - out[-1][1] - 1 <= bridge:
            out[-1] = (out[-1][0], r[1])
        else:
            out.append(tuple(r))
    return out


def _card_bbox(path):
    """Card bbox: the largest bright band after dropping chrome rows.

    The card is the widest/tallest solid bright rectangle; a projection
    finds it without flood-filling a million pixels (which took minutes
    over 200 captures). Reference captures carry a bright header band
    above the card, so the biggest contiguous row/column group wins
    instead of min/max.
    """
    key = _stat_key(path)
    hit = _CARD_CACHE.get(key)
    if hit is not None:
        return hit
    im = cb.load(path)
    mask = im.max(axis=2) > 60
    h, w = mask.shape
    mask[:min(60, h)] = False
    if h > 80:
        mask[h - 80:] = False

    def groups(indices):
        out = []
        start = prev = None
        for i in indices:
            if start is None:
                start = i
            elif i != prev + 1:
                out.append((start, prev))
                start = i
            prev = i
        if start is not None:
            out.append((start, prev))
        return out

    rows = groups(np.flatnonzero(mask.sum(axis=1) >= 0.25 * w))
    if not rows:
        _CARD_CACHE[key] = None
        return None
    y0, y1 = max(rows, key=lambda g: int(mask[g[0]:g[1] + 1].sum()))
    band = mask[y0:y1 + 1]
    cols = groups(np.flatnonzero(band.sum(axis=0) >= 0.25 * band.shape[0]))
    if not cols:
        _CARD_CACHE[key] = None
        return None
    x0, x1 = max(cols, key=lambda g: int(band[:, g[0]:g[1] + 1].sum()))
    bbox = (int(x0), int(y0), int(x1), int(y1))
    _CARD_CACHE[key] = bbox
    return bbox


def _span_mask(im):
    return (
        np.all(np.abs(im - FILL) <= FILL_TOL, axis=2)
        | np.all(np.abs(im - PLUS) <= PLUS_TOL, axis=2)
        | np.all(np.abs(im - PLUS_CORE) <= CORE_TOL, axis=2)
    )


def _plus_len(mask, cx, cy):
    """Length of the plus bars through the slot centre, in pixels."""
    if not (0 <= cy < mask.shape[0] and 0 <= cx < mask.shape[1]):
        return None
    if not mask[cy, cx]:
        return None

    def contig(line, c):
        i = c
        while i > 0 and line[i - 1]:
            i -= 1
        j = c
        while j + 1 < len(line) and line[j + 1]:
            j += 1
        return j - i + 1

    return contig(mask[cy], cx), contig(mask[:, cx], cy)


def _span(im, span, cx, cy):
    """Pixel slot box measured through the centre, or None."""
    h, w = span.shape
    rows = [y for y in range(cy - 7, cy + 8) if 0 <= y < h]
    cols = [x for x in range(cx - 7, cx + 8) if 0 <= x < w]
    xs, ys = [], []
    for y in rows:
        for r in _joined_runs(span[y]):
            if r[0] <= cx <= r[1]:
                xs.append(r)
                break
    for x in cols:
        for r in _joined_runs(span[:, x]):
            if r[0] <= cy <= r[1]:
                ys.append(r)
                break
    if not xs or not ys:
        return None
    x0 = int(round(float(np.median([r[0] for r in xs]))))
    x1 = int(round(float(np.median([r[1] for r in xs]))))
    y0 = int(round(float(np.median([r[0] for r in ys]))))
    y1 = int(round(float(np.median([r[1] for r in ys]))))
    if x1 <= x0 or y1 <= y0:
        return None
    return (x0, y0, x1, y1)


def _corner_radius(fill, box, corner):
    """Circle radius in pixels for one corner, or None.

    inset(dy) is the first fill column from that corner's edge; a rounded
    corner follows inset = r - sqrt(r^2 - (r-dy)^2).  The antialias column
    (1-3 px, constant at every row) is the baseline and is removed first so
    a square corner fits r = 0 instead of a fake large radius.
    """
    x0, y0, x1, y1 = box
    short = min(x1 - x0 + 1, y1 - y0 + 1)
    lim = max(2, int(round(0.4 * short)))
    insets = []
    top = corner[0] == "t"
    left = corner[1] == "l"
    for dy in range(lim):
        yy = y0 + dy if top else y1 - dy
        xs = np.flatnonzero(fill[yy, x0:x1 + 1])
        if xs.size < 2:
            continue
        inset = float(xs[0]) if left else float((x1 - x0) - xs[-1])
        insets.append((dy, inset))
    if not insets:
        return None
    base = min(v for _, v in insets)
    est = []
    for dy, v in insets:
        c = v - base
        if c <= 0:
            continue
        est.append(c + dy + math.sqrt(2.0 * c * dy))
    if not est:
        return 0.0
    return float(np.median(est))


def _slot_radius_design(fill, box, k, slot):
    """Median measured radius in design units; None for circle slots."""
    # The corner fit assumes an axis-aligned box; on a tilted slot the
    # measured box is the AABB's corner, which is not the card's corner.
    if float(slot.get("rotation") or 0.0) != 0.0:
        return None
    short_px = min(box[2] - box[0] + 1, box[3] - box[1] + 1)
    cr = float(slot.get("cornerRadius") or 0.0)
    short_design = min(float(slot["width"]), float(slot["height"]))
    authored = cr if cr > 0 else RADIUS_FACTOR * short_design
    if authored * 2.0 >= short_design - 1e-9:
        return None  # authored as a circle: no rectangle radius to compare
    est = [
        r
        for r in (_corner_radius(fill, box, c) for c in ("tl", "tr", "bl", "br"))
        if r is not None
    ]
    if not est:
        return None
    return float(np.median(est)) / k


def _measure(path, template):
    """All measured facts for one capture of one template (cached)."""
    key = _stat_key(path) + (template["id"],)
    if key in _MEASURE_CACHE:
        return _MEASURE_CACHE[key]
    bbox = _card_bbox(path)
    if bbox is None:
        _MEASURE_CACHE[key] = None
        return None
    im = cb.load(path)
    bx0, by0, bx1, by1 = bbox
    cw = float(template["canvas"]["width"])
    ch = float(template["canvas"]["height"])
    kx = (bx1 - bx0 + 1) / cw
    ky = (by1 - by0 + 1) / ch
    k = (kx + ky) / 2.0
    span = _span_mask(im)
    # Both plus tones (189 bars, 147 core) are in this channel range;
    # fill 242 and white 255 are outside it.
    plus_mask = (im.min(axis=2) >= 129) & (im.max(axis=2) <= 209)
    fill_exact = None

    slots = []
    for slot in template["slots"]:
        cx = int(round(bx0 + (slot["x"] + slot["width"] / 2.0) * kx))
        cy = int(round(by0 + (slot["y"] + slot["height"] / 2.0) * ky))
        box = _span(im, span, cx, cy)
        if box is None:
            slots.append(None)
            continue
        px0, py0, px1, py1 = box
        rec = {
            "box": (
                (px0 - bx0) / kx,
                (py0 - by0) / ky,
                (px1 + 1 - bx0) / kx,
                (py1 + 1 - by0) / ky,
            ),
            "radius": None,
            "fill_ok": False,
            "fill_colour": None,
            "plus": "missing",
        }
        if fill_exact is None:
            fill_exact = np.all(im == 242, axis=2)
        rec["radius"] = _slot_radius_design(fill_exact, box, k, slot)
        pl = _plus_len(plus_mask, cx, cy)
        rec["plus_len"] = None if pl is None else (
            pl[0] / kx, pl[1] / ky)

        # fill colour: modal RGB inside the box, 3 px inset
        sx0, sy0 = px0 + 3, py0 + 3
        sx1, sy1 = px1 - 2, py1 - 2
        if sx1 <= sx0 or sy1 <= sy0:
            sx0, sy0, sx1, sy1 = px0, py0, px1 + 1, py1 + 1
        colour = _modal_rgb(im[sy0:sy1, sx0:sx1])
        rec["fill_colour"] = colour
        rec["fill_ok"] = colour == (242, 242, 242)

        # plus: padded search, +/-16 of #BDBDBD, modal of those pixels
        short = min(px1 - px0 + 1, py1 - py0 + 1)
        pad = int(round(0.08 * short))
        qx0, qy0 = max(0, px0 - pad), max(0, py0 - pad)
        qx1, qy1 = min(im.shape[1] - 1, px1 + pad), min(im.shape[0] - 1, py1 + pad)
        sub = im[qy0:qy1 + 1, qx0:qx1 + 1]
        pmask = np.all(np.abs(sub - PLUS) <= PLUS_TOL, axis=2)
        count = int(pmask.sum())
        if count < 20:
            rec["plus"] = "missing"
        elif _modal_rgb(sub[pmask]) == (189, 189, 189):
            rec["plus"] = "ok"
        else:
            rec["plus"] = "wrong"
        slots.append(rec)

    caption = template.get("caption")
    cap_box = None
    cap_na = caption is None
    if caption is not None:
        card_h = by1 - by0 + 1
        scan0 = by0 + int(round(0.75 * (card_h - 1)))
        # bottom 12%-100% of the bottom-25% scan band
        band0 = by0 + int(round((0.75 + 0.12 * 0.25) * (card_h - 1)))
        region = im[scan0:by1 + 1, bx0:bx1 + 1]
        dark = region.max(axis=2) < 140
        # Rounded card corners leave dark page pixels inside the card
        # bbox; they touch the card's left/right/bottom edge, the date
        # text never does.
        comps = [
            c for c in cb.label(dark)
            if c[0] >= 8
            and c[1] > 2
            and c[3] < (bx1 - bx0) - 2
            and scan0 + c[4] < by1 - 2
        ]
        keep = [c for c in comps if scan0 + c[2] >= band0]
        if keep:
            ux0 = min(c[1] for c in keep) + bx0
            uy0 = min(c[2] for c in keep) + scan0
            ux1 = max(c[3] for c in keep) + bx0
            uy1 = max(c[4] for c in keep) + scan0
            cap_box = (
                (ux0 - bx0) / kx,
                (uy0 - by0) / ky,
                (ux1 + 1 - bx0) / kx,
                (uy1 + 1 - by0) / ky,
            )

    out = {
        "bbox": bbox,
        "kx": kx,
        "ky": ky,
        "slots": slots,
        "caption": cap_box,
        "caption_na": cap_na,
    }
    _MEASURE_CACHE[key] = out
    return out


def _layout_iou(ours_path, ref_path):
    """IoU of the slot-area mask (fill + plus + core) over the card.

    Independent of span: it compares the union of all slots, so a layout
    whose reference slots touch is still verifiable.
    """
    def crop(path):
        b = _card_bbox(path)
        if b is None:
            return None
        x0, y0, x1, y1 = b
        return Image.open(path).convert("RGB").crop(
            (x0, y0, x1 + 1, y1 + 1))

    def mask(im):
        v = np.asarray(im).astype(int)
        return (v.max(axis=2) <= 248) & (v.min(axis=2) >= 130)

    a = crop(ours_path)
    b = crop(ref_path)
    if a is None or b is None:
        return None
    b = b.resize(a.size)
    ma, mb = mask(a), mask(b)
    union = int((ma | mb).sum())
    return float((ma & mb).sum()) / union if union else None


def _fmt(v, nd=2):
    if v is None:
        return ""
    if abs(v) < 0.005:
        v = 0.0
    return f"{v:.{nd}f}"


def _delta(a, b):
    if a is None or b is None:
        return None
    return [a[i] - b[i] for i in range(4)]


def _summary_stats(values):
    if not values:
        return None
    arr = np.abs(np.asarray(values, dtype=float))
    return (float(np.median(arr)), float(np.percentile(arr, 90)), int((arr <= 5.0).sum()), len(arr))


def _audit_layout(lid, template, ours_dir, ref_dir):
    ours_path = os.path.join(ours_dir, lid + ".png")
    ref_path = os.path.join(ref_dir, lid + ".png")
    ours = _measure(ours_path, template)
    ref = _measure(ref_path, template)
    if ours is None or ref is None:
        return None
    rows = []
    for i, slot in enumerate(template["slots"]):
        o = ours["slots"][i]
        r = ref["slots"][i]
        ob = o["box"] if o else None
        rb = r["box"] if r else None
        d = _delta(ob, rb)
        dr = None
        if o and r and o["radius"] is not None and r["radius"] is not None:
            dr = o["radius"] - r["radius"]
        rows.append(
            {
                "slot": i,
                "ours": o,
                "ref": r,
                "box": ob,
                "ref_box": rb,
                "delta": d,
                "dradius": dr,
                "fill_ok": o["fill_ok"] if o else None,
                "plus": o["plus"] if o else None,
                "plus_d": None if not (o and r and o.get("plus_len")
                                        and r.get("plus_len")) else
                [o["plus_len"][i] - r["plus_len"][i] for i in (0, 1)],
                "missing": ob is None or rb is None,
            }
        )
    cap_delta = _delta(ours["caption"], ref["caption"])
    return {
        "id": lid,
        "category": template["category"],
        "rotated": any(float(s.get("rotation") or 0) != 0 for s in template["slots"]),
        "rows": rows,
        "cap_ours": ours["caption"],
        "cap_ref": ref["caption"],
        "cap_na": ours["caption_na"],
        "cap_delta": cap_delta,
    }


def _layout_max(result):
    vals = []
    for row in result["rows"]:
        if row["delta"] is not None:
            vals.extend(abs(v) for v in row["delta"])
        if row["dradius"] is not None:
            vals.append(abs(row["dradius"]))
    if result["cap_delta"] is not None:
        vals.extend(abs(v) for v in result["cap_delta"])
    return max(vals) if vals else None


def _print_layout(result, out=sys.stdout):
    print(f"LAYOUT {result['id']}  category={result['category']}", file=out)
    if result["rotated"]:
        print("  note: rotated slots measured as axis-aligned spans (approximate)", file=out)
    head = (
        "  slot | ours x0     y0     x1     y1      r   | "
        "dx0     dy0     dx1     dy1     dr   | fill plus    | caption"
    )
    print(head, file=out)
    for row in result["rows"]:
        b = row["box"]
        o = row["ours"]
        left = (
            f"{row['slot']:>4} | "
            + (
                f"{b[0]:7.1f} {b[1]:6.1f} {b[2]:6.1f} {b[3]:6.1f} "
                f"{(o['radius'] if o and o['radius'] is not None else float('nan')):6.1f}"
                if b
                else f"{'missing':^37}"
            )
            + " | "
        )
        if row["missing"]:
            mid = f"{'missing':^45}"
        else:
            d = row["delta"]
            mid = (
                f"{_fmt(d[0]):>7} {_fmt(d[1]):>7} {_fmt(d[2]):>7} "
                f"{_fmt(d[3]):>7} {_fmt(row['dradius']):>7}"
            )
        fill = "ok" if row["fill_ok"] else ("bad" if row["fill_ok"] is False else "-")
        plus = row["plus"] or "-"
        cap = ""
        if row["slot"] == 0:
            if result["cap_na"]:
                cap = "n/a"
            elif result["cap_delta"] is not None:
                cd = result["cap_delta"]
                cap = "(" + ",".join(_fmt(v) for v in cd) + ")"
            else:
                cap = "none"
        print(f"{left}{mid} | {fill:<4} {plus:<6} | {cap}", file=out)
    if result["cap_na"]:
        print("  caption: n/a (template has none)", file=out)
    elif result["cap_ours"] and result["cap_ref"]:
        print(
            "  caption: bbox ours="
            + "(" + ",".join(_fmt(v, 1) for v in result["cap_ours"]) + ")"
            + " ref=(" + ",".join(_fmt(v, 1) for v in result["cap_ref"]) + ")",
            file=out,
        )
    elif result["cap_ours"] or result["cap_ref"]:
        side = "ours" if result["cap_ours"] else "ref"
        print(f"  caption: only {side} present", file=out)
    else:
        print("  caption: none (no dark ink in band)", file=out)
    mx = _layout_max(result)
    print(f"  max|delta| = {_fmt(mx) if mx is not None else 'n/a'}", file=out)


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--csv", default=None, help="write per-slot CSV here")
    ap.add_argument("--layout", action="append", default=None, metavar="ID",
                    help="only these layout ids (repeatable)")
    ap.add_argument("--ours", default=os.path.join("preview", "plain"))
    ap.add_argument("--ref", default=os.path.join("ref_plain", "layouts"))
    ap.add_argument("--quiet", action="store_true")
    args = ap.parse_args(argv)

    for d in (args.ours, args.ref):
        if not os.path.isdir(d):
            ap.error(f"not a directory: {d}")

    with open(os.path.join(ROOT, "assets", "templates", "templates.json"), encoding="utf-8") as f:
        templates = {t["id"]: t for t in json.load(f)["templates"]}

    if args.layout:
        wanted, seen = [], set()
        for lid in args.layout:
            if lid not in seen:
                seen.add(lid)
                wanted.append(lid)
    else:
        wanted = sorted(templates)

    audited, skipped = [], []
    for lid in wanted:
        template = templates.get(lid)
        ours_path = os.path.join(args.ours, lid + ".png")
        ref_path = os.path.join(args.ref, lid + ".png")
        if template is None:
            skipped.append((lid, "no template"))
        elif not os.path.isfile(ours_path):
            skipped.append((lid, "missing ours"))
        elif not os.path.isfile(ref_path):
            skipped.append((lid, "missing ref"))
        else:
            result = _audit_layout(lid, template, args.ours, args.ref)
            if result is None:
                skipped.append((lid, "card not found"))
            else:
                audited.append(result)

    main_rows = [r for r in audited if r["id"] not in LIMITED]
    approx_rows = [r for r in audited if r["id"] in LIMITED]

    # ---- aggregates (main pass) ----
    edge = {"x0": [], "y0": [], "x1": [], "y1": []}
    radii = []
    measured_slots = 0
    missing_slots = 0
    for res in main_rows:
        for row in res["rows"]:
            if row["missing"]:
                missing_slots += 1
                continue
            measured_slots += 1
            for name, v in zip(("x0", "y0", "x1", "y1"), row["delta"]):
                edge[name].append(v)
            if row["dradius"] is not None:
                radii.append(row["dradius"])

    plus_deltas = [abs(v) for r in main_rows for row in r["rows"]
                   for v in (row["plus_d"] or [])]

    fill_total = sum(1 for r in main_rows for row in r["rows"] if not row["missing"])
    fill_ok = sum(1 for r in main_rows for row in r["rows"] if not row["missing"] and row["fill_ok"])
    plus_ok = sum(1 for r in main_rows for row in r["rows"] if not row["missing"] and row["plus"] == "ok")

    cap_both = [r for r in main_rows if r["cap_delta"] is not None]
    cap_edges = {"x0": [], "y0": [], "x1": [], "y1": []}
    for res in cap_both:
        for name, v in zip(("x0", "y0", "x1", "y1"), res["cap_delta"]):
            cap_edges[name].append(v)
    cap_all5 = sum(1 for res in cap_both if max(abs(v) for v in res["cap_delta"]) <= 5.0)
    cap_templates = sum(1 for r in main_rows if not r["cap_na"])

    categories = {}
    for res in main_rows:
        c = categories.setdefault(res["category"], {"layouts": 0, "slots": 0, "missing": 0, "max": 0.0})
        c["layouts"] += 1
        for row in res["rows"]:
            if row["missing"]:
                c["missing"] += 1
            else:
                c["slots"] += 1
        mx = _layout_max(res)
        if mx is not None:
            c["max"] = max(c["max"], mx)

    # ---- per-layout tables ----
    if not args.quiet:
        for res in audited:
            tag = ("  [APPROXIMATE]" if res["id"] in APPROXIMATE else
                   "  [MERGED-SPAN]" if res["id"] in MERGED_SPAN else "")
            if tag:
                print(f"\n--- {res['id']}{tag} ---")
            _print_layout(res)

    # ---- summary ----
    print()
    print("SUMMARY")
    print(f"layouts audited: {len(audited)}")
    print(f"layouts skipped: {len(skipped)}")
    if skipped:
        print("skipped: " + ", ".join(f"{lid} ({why})" for lid, why in skipped))
    print(f"slots measured: {measured_slots}")
    print(f"slots missing: {missing_slots}")

    print()
    print("EDGE DELTAS (abs, design units)")
    print(f"{'edge':<5}{'n':>6}{'median':>10}{'p90':>10}{'<=5':>8}")
    for name in ("x0", "y0", "x1", "y1"):
        st = _summary_stats(edge[name])
        if st:
            print(f"{name:<5}{st[3]:>6}{st[0]:>10.2f}{st[1]:>10.2f}{st[2]:>8}")
        else:
            print(f"{name:<5}{0:>6}{'n/a':>10}{'n/a':>10}{0:>8}")

    print()
    print("RADIUS")
    if radii:
        arr = np.abs(np.asarray(radii, dtype=float))
        print(f"n={len(radii)} median={np.median(arr):.2f} <=2={int((arr <= 2.0).sum())}")
    else:
        print("n=0")

    print()
    print("PLUS SIZE (design, |ours-ref| per bar)")
    if plus_deltas:
        arr = np.abs(np.asarray(plus_deltas, dtype=float))
        print(f"n={len(plus_deltas)} median={np.median(arr):.2f} "
              f"<=5={int((arr <= 5.0).sum())}")
    else:
        print("n=0")

    print()
    print("COLOUR")
    print(f"fill exact: {fill_ok}/{fill_total}")
    print(f"plus exact: {plus_ok}/{fill_total}")

    print()
    print("CAPTIONS")
    print(f"templates with caption: {cap_templates}")
    print(f"both measured: {len(cap_both)}")
    if cap_both:
        for name in ("x0", "y0", "x1", "y1"):
            st = _summary_stats(cap_edges[name])
            print(f"{name}: n={st[3]} median={st[0]:.2f}")
        print(f"all 4 edges <=5: {cap_all5}/{len(cap_both)}")
    else:
        print("all 4 edges <=5: 0/0")

    print()
    print("CATEGORIES (main pass)")
    print(f"{'category':<12}{'layouts':>8}{'slots':>8}{'missing':>8}{'max|d|':>10}")
    for name in sorted(categories):
        c = categories[name]
        print(f"{name:<12}{c['layouts']:>8}{c['slots']:>8}{c['missing']:>8}{c['max']:>10.2f}")

    print()
    print("MEASUREMENT-LIMITED (excluded from the counts above)")
    if not approx_rows:
        print("none")
    iou_pass = 0
    for res in approx_rows:
        iou = _layout_iou(os.path.join(args.ours, res["id"] + ".png"),
                          os.path.join(args.ref, res["id"] + ".png"))
        ok = iou is not None and iou >= IOU_MIN
        if ok:
            iou_pass += 1
        why = ("merged slots in ref" if res["id"] in MERGED_SPAN
               else "partial plus marks in ref")
        print(
            f"{res['id']}: slot-mask IoU "
            f"{_fmt(iou, 4) if iou is not None else 'n/a'} "
            f"({'OK' if ok else 'FAIL'} >= {IOU_MIN}) [{why}]"
        )
    print(f"slot-mask IoU >= {IOU_MIN}: {iou_pass}/{len(approx_rows)}")

    # ---- csv ----
    if args.csv:
        header = [
            "layout", "category", "slot", "dx0", "dy0", "dx1", "dy1",
            "dradius", "fill_ok", "plus",
            "dcap_x0", "dcap_y0", "dcap_x1", "dcap_y1",
        ]
        try:
            with open(args.csv, "w", newline="", encoding="utf-8") as f:
                w = csv.writer(f)
                w.writerow(header)
                for res in audited:
                    for row in res["rows"]:
                        d = row["delta"]
                        fill = "" if row["fill_ok"] is None else str(row["fill_ok"])
                        plus = row["plus"] or ""
                        cap = [""] * 4
                        if row["slot"] == 0 and res["cap_delta"] is not None:
                            cap = [_fmt(v) for v in res["cap_delta"]]
                        w.writerow([
                            res["id"], res["category"], row["slot"],
                            *([_fmt(v) for v in d] if d else ["", "", "", ""]),
                            _fmt(row["dradius"]),
                            fill, plus, *cap,
                        ])
        except OSError as exc:
            print(f"error: cannot write --csv {args.csv}: {exc}", file=sys.stderr)
            return 2

    return 0


if __name__ == "__main__":
    sys.exit(main())
