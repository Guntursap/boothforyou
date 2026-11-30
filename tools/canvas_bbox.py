#!/usr/bin/env python3
"""Measure a phone capture of a booth canvas, in the layout's design units.

The original app and this clone do not agree on canvas pixel aspect
(measured: ref polaroid_1 kx 2.483 / ky 1.765), so every number is
reported per axis: kx = designW / frameColumns, ky = designH / frameRows.

Frame: columns whose non-black fraction (max(r,g,b) > 45) exceeds 0.5,
and the longest run of rows inside them that are almost entirely lit
(> 0.9, gaps up to 25 rows bridged). Row runs must be joined, not
thresholded: a full-screen capture keeps the app's chrome below the
canvas (layout picker, tool rail), which is also over 0.5 lit and would
stretch the frame over the UI; on the original Thanksgiving captures the
joined run reproduces the canvas exactly (polaroid_1: 23..457 x
179..698, kx 2.483 / ky 2.481, i.e. square canvas pixels).

Cream mask: |rgb - (255,241,220)|max < 35. Fixed row bands (0-20 / 20-80
/ 80-100%) cannot describe a theme canvas: the slot frame spans ~18-76% of
it, so the bands clip the numbers they report. Instead the cream is split
into connected components: the frame-sized ones are the slot group, and
the rest are assigned by their rows to title (above) or bottom (below).
Each group reports the union bbox plus a pixel count. There is no side
exclusion: grid slots start at x 40 of 1080, so an 8% margin cut them.

Usage:
  canvas_bbox.py shot.png [--design W H] [--ref ref.png]
  canvas_bbox.py --design 1080 1290 --shot shot.png --ref ref.png
"""
import argparse
import json
import os
import sys

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SKIN_ID = "happy_thanksgiving"
CREAM = np.array([255, 241, 220])
CREAM_TOL = 35
BLACK = 45


def load(path):
    im = Image.open(path).convert("RGB")
    return np.asarray(im, dtype=np.int16)


def runs_of(mask):
    out, start = [], None
    for i, on in enumerate(mask):
        if on and start is None:
            start = i
        elif not on and start is not None:
            out.append((start, i - 1))
            start = None
    if start is not None:
        out.append((start, len(mask) - 1))
    return out


def longest(mask, bridge=25):
    joined = []
    for r in runs_of(mask):
        if joined and r[0] - joined[-1][1] <= bridge:
            joined[-1] = (joined[-1][0], r[1])
        else:
            joined.append(r)
    return max(joined, key=lambda r: r[1] - r[0]) if joined else None


def _cream_hits(cream, rect, kx, ky, kx_tol=3.0):
    """Fraction of a slot rect's border midpoints that sit on cream."""
    rx0, ry0, rx1, ry1 = rect
    mid_x = (rx0 + rx1) / 2
    mid_y = (ry0 + ry1) / 2
    pts = [(mid_x, ry0), (mid_x, ry1), (rx0, mid_y), (rx1, mid_y)]
    hgt, wid = cream.shape
    hits = 0
    for dx, dy in pts:
        px, py = int(round(dx / kx)), int(round(dy / ky))
        window = cream[max(0, py - 2):py + 3, max(0, px - 2):px + 3]
        if window.any():
            hits += 1
    return hits / len(pts)


def frame_rect(rgb, design, rects=None):
    """Locate the canvas by the design aspect, on a 1-D width scan.

    The canvas is centred horizontally and its height follows from the
    layout's own aspect, so one parameter (the width) plus the top offset
    fully describes it. Scans widths from wide to narrow, scores each by
    how solidly lit the implied rectangle is (integral image, so each
    candidate is O(1)) and returns the largest candidate that is mostly
    lit. Row/column fraction thresholds failed on tall strips and collage
    canvases because the layout picker below the canvas is lit too.
    """
    lit = (rgb.max(axis=2) > BLACK).astype(np.int32)
    h, w = lit.shape
    aspect = design[1] / design[0]
    row_cum = np.cumsum(np.cumsum(lit, axis=0), axis=1)

    def area(x0, y0, x1, y1):
        return (
            row_cum[y1, x1]
            - (row_cum[y0 - 1, x1] if y0 else 0)
            - (row_cum[y1, x0 - 1] if x0 else 0)
            + (row_cum[y0 - 1, x0 - 1] if (y0 and x0) else 0)
        )

    cands = []
    for wc in range(int(0.15 * w), w + 1):
        hc = int(round(wc * aspect))
        if hc < 0.1 * h or hc > h:
            continue
        x0 = int(round((w - wc) / 2))
        x1 = x0 + wc - 1
        if x1 >= w:
            x0, x1 = w - wc, w - 1
        span = float(wc * hc)
        for y0 in range(0, h - hc + 1, 2):
            cov = area(x0, y0, x1, y0 + hc - 1) / span
            if cov < 0.75:
                continue
            score = span * cov * cov
            cands.append((score, (x0, y0, x1, y0 + hc - 1)))
    if not cands:
        raise SystemExit("no canvas frame matches the design aspect")
    cands.sort(reverse=True)
    if not rects:
        return cands[0][1]
    # Cross-check each candidate against the layout's own slot rects: the
    # cream frames must land on them. Without this a smaller rectangle
    # whose aspect happens to match wins on coverage alone (measured on
    # story_split_2: 334x594 px, kx 3.23 instead of 2.48), scaling every
    # number in the report by 30%.
    cream = np.abs(rgb - CREAM).max(axis=2) < CREAM_TOL
    fallback = cands[0][1]
    for _, box in cands[:40]:
        bx0, by0, bx1, by1 = box
        kx = design[0] / (bx1 - bx0 + 1)
        ky = design[1] / (by1 - by0 + 1)
        hits = [_cream_hits(cream, r, kx, ky) for r in rects]
        if hits and sum(hits) / len(hits) >= 0.6:
            return box
    return fallback


def label(mask):
    """4-connected components, largest area first.

    Flood-fills only the set pixels (a cream mask is a few thousand pixels
    per capture) instead of scanning the whole image, which made the
    100-capture audit take minutes.
    """
    ys, xs = np.where(mask)
    pts = set(zip(ys.tolist(), xs.tolist()))
    out = []
    while pts:
        seed = pts.pop()
        stack = [seed]
        n = 0
        x0 = x1 = seed[1]
        y0 = y1 = seed[0]
        while stack:
            cy, cx = stack.pop()
            n += 1
            if cx < x0:
                x0 = cx
            if cx > x1:
                x1 = cx
            if cy < y0:
                y0 = cy
            if cy > y1:
                y1 = cy
            for nb in ((cy + 1, cx), (cy - 1, cx), (cy, cx + 1), (cy, cx - 1)):
                if nb in pts:
                    pts.remove(nb)
                    stack.append(nb)
        out.append((n, x0, y0, x1, y1))
    return sorted(out, reverse=True)


def mapped_slots(layout, skin):
    """Mirror of BandMappedSlotPlacement + SlotGeometryResolver (no inset)."""
    canvas_w = layout["canvas"]["width"]
    canvas_h = layout["canvas"]["height"]
    bands = skin.get("bands") or {}
    design_h = bands.get("designHeight", canvas_h)
    dyy = canvas_h / design_h if design_h else 1.0
    header_b = bands.get("header", 0)
    footer_b = bands.get("footer", 0) * dyy
    body_h = canvas_h - header_b - footer_b
    slots = layout["slots"]
    if not slots:
        return []
    group_top = min(s["y"] for s in slots)
    group_bottom = max(s["y"] + s["height"] for s in slots)
    k = body_h / canvas_h if canvas_h else 1.0
    if group_bottom > group_top:
        k = 0.845 * body_h / (group_bottom - group_top)
        if k > 1.0:
            k = 1.0
    win = skin.get("window") or {}
    authored = skin.get("slotLayouts")
    authored_ok = not authored or layout["id"] in authored
    skin_slots = skin.get("slots") or []
    out = []
    for i, s in enumerate(slots):
        if authored_ok and i < len(skin_slots):
            x = skin_slots[i].get("x", s["x"])
            y = skin_slots[i].get("y", s["y"])
            w = skin_slots[i].get("width", s["width"])
            h = skin_slots[i].get("height", s["height"])
        else:
            x = s["x"]
            w = s["width"]
            y = 0.176 * canvas_h + (s["y"] - group_top) * k
            h = s["height"] * k
            radius = s.get("cornerRadius", 0)
            if radius * 2 >= s["width"] - 0.5 and radius * 2 >= s["height"] - 0.5:
                d = min(w, h)
                x = s["x"] + s["width"] / 2 - d / 2
                y = y + h / 2 - d / 2
                w = d
                h = d
        stroke = (win.get("width", 0) + win.get("rimWidth", 0)) * min(w, h) + 1.0
        out.append({
            "rect": (x, y, x + w, y + h),
            "thickness": stroke,
            "radius": s.get("cornerRadius") or 0.066 * min(w, h),
        })
    return out


def ref_frames(rgb, frame, kx, ky):
    """Slot frames found on the capture itself, no layout rects involved.

    Cream components are labelled and the frame-sized ones merged into
    groups (a turkey or a slot crossing the frame splits it into arcs whose
    union is still the frame box). Returns outer boxes in design units,
    sorted top-to-bottom then left-to-right.
    """
    x0, y0, x1, y1 = frame
    sub = rgb[y0:y1 + 1, x0:x1 + 1]
    cream = np.abs(sub - CREAM).max(axis=2) < CREAM_TOL
    # A one-pixel frame (strips render the canvas ~200 px wide) breaks into
    # dashes; dilating by one closes the gaps before labelling.
    cream = cream | np.roll(cream, 1, axis=0) | np.roll(cream, -1, axis=0) \
        | np.roll(cream, 1, axis=1) | np.roll(cream, -1, axis=1)
    hgt, wid = cream.shape
    boxes = []
    for area, cx0, cy0, cx1, cy1 in label(cream):
        bw, bh = cx1 - cx0 + 1, cy1 - cy0 + 1
        fill = area / max(bw * bh, 1)
        if bw < 0.25 * wid or bh < 0.10 * hgt:
            continue
        if fill > 0.35:
            continue
        boxes.append([cx0, cy0, cx1, cy1])
    merged = []
    for b in sorted(boxes):
        for m in merged:
            same_rows = abs(b[1] - m[1]) < 0.05 * hgt and \
                abs(b[3] - m[3]) < 0.05 * hgt
            uw = max(b[2], m[2]) - min(b[0], m[0]) + 1
            uh = max(b[3], m[3]) - min(b[1], m[1]) + 1
            # Arcs of one frame (split by a turkey) are side by side and the
            # union stays frame-shaped; neighbouring slots are also side by
            # side but their union is much wider than tall.
            wide_ok = uw / max(uh, 1) <= 1.6
            bridged = False
            if same_rows and wide_ok:
                lo, hi = min(b[2], m[2]), max(b[0], m[0])
                if hi - lo > 1:
                    band = cream[
                        max(0, min(b[1], m[1])):min(hgt, min(b[1], m[1]) + 6),
                        lo + 1:hi,
                    ]
                    bridged = bool(band.any())
            wide_ok = wide_ok and bridged
            if (not (b[2] < m[0] - 3 or b[0] > m[2] + 3 or
                     b[3] < m[1] - 3 or b[1] > m[3] + 3)) or \
                    (same_rows and wide_ok):
                m[0], m[1] = min(m[0], b[0]), min(m[1], b[1])
                m[2], m[3] = max(m[2], b[2]), max(m[3], b[3])
                break
        else:
            merged.append(list(b))
    out = [
        [round(m[0] * kx, 1), round(m[1] * ky, 1),
         round(m[2] * kx, 1), round(m[3] * ky, 1)]
        for m in merged
    ]
    out.sort(key=lambda r: (round(r[1] / 10), r[0]))
    return out


def _frame_edges(cream, rect, kx, ky):
    """Outer box and stroke thickness of one slot frame.

    Rays start just outside the rect's centre and walk outwards until they
    hit the cream ring, then run to the outer edge; the median over three
    offsets per axis rejects decor. A profile fallback covers frames a ray
    cannot reach (thin strips, decor in front of an edge).
    """
    rx0, ry0, rx1, ry1 = rect
    w, h = rx1 - rx0, ry1 - ry0
    if w <= 0 or h <= 0:
        return None
    hgt, wid = cream.shape

    def ray(cx, cy, dx, dy, limit):
        px, py, steps = cx + dx, cy + dy, 0
        while (0 <= px < wid and 0 <= py < hgt and steps <= limit
               and not cream[py, px]):
            px += dx
            py += dy
            steps += 1
        if steps > limit or not (0 <= px < wid and 0 <= py < hgt):
            return None
        inner = (px, py)
        while 0 <= px < wid and 0 <= py < hgt and cream[py, px]:
            px += dx
            py += dy
        return inner, (px - dx, py - dy)

    def collect():
        found = {}
        for frac in (0.3, 0.5, 0.7):
            cx = min(wid - 1, max(0, int((rx0 + frac * w) / kx)))
            cy = min(hgt - 1, max(0, int((ry0 + frac * h) / ky)))
            limit = int(0.6 * max(w / kx, h / ky)) + 8
            for name, dx, dy in (("left", -1, 0), ("right", 1, 0),
                                 ("top", 0, -1), ("bottom", 0, 1)):
                hit = ray(cx, cy, dx, dy, limit)
                if hit:
                    found.setdefault(name, []).append(hit)
        return found

    def span(found, name, axis):
        hits = found.get(name) or []
        if not hits:
            return None
        if axis == "x":
            inn = sorted(t[0][0] for t in hits)
            out = sorted(t[1][0] for t in hits)
        else:
            inn = sorted(t[0][1] for t in hits)
            out = sorted(t[1][1] for t in hits)
        n = len(hits)
        return inn[n // 2], out[n // 2]

    found = collect()
    left = span(found, "left", "x")
    right = span(found, "right", "x")
    top = span(found, "top", "y")
    bottom = span(found, "bottom", "y")
    if None in (left, right, top, bottom):
        wx0 = max(0, int((rx0 - 0.12 * w) / kx))
        wx1 = min(wid - 1, int((rx1 + 0.12 * w) / kx))
        wy0 = max(0, int((ry0 - 0.12 * h) / ky))
        wy1 = min(hgt - 1, int((ry1 + 0.12 * h) / ky))
        if wx1 <= wx0 or wy1 <= wy0:
            return None
        sub = cream[wy0:wy1 + 1, wx0:wx1 + 1]
        rows = sub.sum(axis=1) >= 0.5 * w / kx
        cols = sub.sum(axis=0) >= 0.5 * h / ky

        def near(runs, target, offset):
            if not runs:
                return None
            r = min(runs, key=lambda t: abs((offset + t[0]) - target))
            return offset + r[0], offset + r[1]

        rr, cc = runs_of(rows), runs_of(cols)
        top = near(rr, ry0 / ky, wy0)
        bottom = near(rr, ry1 / ky, wy0)
        left = near(cc, rx0 / kx, wx0)
        right = near(cc, rx1 / kx, wx0)
        if None in (left, right, top, bottom):
            return None
    bbox = [left[1] * kx, top[1] * ky, right[1] * kx, bottom[1] * ky]
    thick = [
        max(1.0, abs(right[0] - right[1]) * kx),
        max(1.0, abs(left[0] - left[1]) * kx),
        max(1.0, abs(top[0] - top[1]) * ky),
        max(1.0, abs(bottom[0] - bottom[1]) * ky),
    ]
    zone = np.zeros_like(cream)
    zone[
        max(0, int(bbox[1] / ky) - 3):int(bbox[3] / ky) + 3,
        max(0, int(bbox[0] / kx) - 3):int(bbox[2] / kx) + 3,
    ] = True
    thick.sort()
    return {
        "bbox": bbox,
        "pixels": int((cream & zone).sum()),
        "thickness": thick[len(thick) // 2],
    }


def measure_cream(rgb, frame, kx, ky, rects=None):
    """Cream groups: slot frame(s), header decor, footer decor.

    Cream pixels are also side sparkles and the date pill, so a fixed
    "largest area" pivot picks the pill on layouts whose slot frames are
    thin arcs. The slot group is instead every component whose bounding
    box is at least 5% of the biggest one (the frames), and the other two
    groups are the components above and below that row span. Small cream
    items that sit inside the slot rows (body sparkles) are ignored.
    """
    x0, y0, x1, y1 = frame
    sub = rgb[y0:y1 + 1, x0:x1 + 1]
    cream = np.abs(sub - CREAM).max(axis=2) < CREAM_TOL
    comps = label(cream)
    if not comps:
        empty = {"bbox": None, "pixels": 0}
        return {"title": empty, "slot": dict(empty), "bottom": dict(empty)}
    def bbox_area(c):
        return (c[3] - c[1] + 1) * (c[4] - c[2] + 1)
    # With the layout's slot rects, measure each frame by edge sampling:
    # the outer edge and the stroke thickness along three centre lines per
    # axis. A bbox over "all cream inside the rect" is not the frame (on
    # polaroid_1 the title's ink reaches into the rect, and on
    # grid_quad_card_4 a body sparkle is fused to a frame corner, which
    # dragged the component bbox 11 design units outwards).
    if rects:
        sampled = [_frame_edges(cream, r, kx, ky) for r in rects]
        sampled = [s for s in sampled if s is not None]
        if not sampled:
            empty = {"bbox": None, "pixels": 0}
            return {"title": empty, "slot": dict(empty), "bottom": dict(empty)}
        bx0 = min(s["bbox"][0] for s in sampled)
        by0 = min(s["bbox"][1] for s in sampled)
        bx1 = max(s["bbox"][2] for s in sampled)
        by1 = max(s["bbox"][3] for s in sampled)
        edges = [s["thickness"] for s in sampled if s["thickness"]]
        slot_group = {
            "bbox": [round(bx0, 1), round(by0, 1), round(bx1, 1), round(by1, 1)],
            "pixels": int(sum(s["pixels"] for s in sampled)),
            "thickness": round(sum(edges) / len(edges), 1) if edges else None,
        }
        top_py = int(by0 / ky)
        bottom_py = int(by1 / ky)
        out = {"slot": slot_group}
        for key, members in (
            ("title", [c for c in comps if c[4] < top_py]),
            ("bottom", [c for c in comps if c[2] > bottom_py]),
        ):
            if not members:
                out[key] = {"bbox": None, "pixels": 0}
                continue
            out[key] = {
                "bbox": [
                    round(min(m[1] for m in members) * kx, 1),
                    round(min(m[2] for m in members) * ky, 1),
                    round(max(m[3] for m in members) * kx, 1),
                    round(max(m[4] for m in members) * ky, 1),
                ],
                "pixels": int(sum(m[0] for m in members)),
            }
        return out
    biggest = max(bbox_area(c) for c in comps)
    slots = [c for c in comps if bbox_area(c) >= 0.05 * biggest]
    top = min(c[2] for c in slots)
    bottom_edge = max(c[4] for c in slots)
    groups = {
        "title": [c for c in comps if c[4] < top],
        "slot": slots,
        "bottom": [c for c in comps if c[2] > bottom_edge],
    }
    out = {}
    for key, members in groups.items():
        if not members:
            out[key] = {"bbox": None, "pixels": 0}
            continue
        bx0 = min(m[1] for m in members)
        by0 = min(m[2] for m in members)
        bx1 = max(m[3] for m in members)
        by1 = max(m[4] for m in members)
        out[key] = {
            "bbox": [
                round(bx0 * kx, 1),
                round(by0 * ky, 1),
                round(bx1 * kx, 1),
                round(by1 * ky, 1),
            ],
            "pixels": int(sum(m[0] for m in members)),
        }
    return out


def measure(path, design, rects=None):
    rgb = load(path)
    frame = frame_rect(rgb, design, rects)
    x0, y0, x1, y1 = frame
    kx = design[0] / (x1 - x0 + 1)
    ky = design[1] / (y1 - y0 + 1)
    out = {
        "path": path,
        "design": list(design),
        "frame": {
            "px": [x0, y0, x1, y1],
            "bbox": [0.0, 0.0, round(design[0], 1), round(design[1], 1)],
        },
        "kx": round(kx, 3),
        "ky": round(ky, 3),
    }
    out.update(measure_cream(rgb, frame, kx, ky, rects))
    return out


def delta(ref, shot):
    d = {}
    for key in ("title", "slot", "bottom"):
        a = ref[key]["bbox"]
        b = shot[key]["bbox"]
        if a is None or b is None:
            d[key] = None
            continue
        d[key] = {
            "bbox": [round(y - x, 1) for x, y in zip(a, b)],
            "pixels": shot[key]["pixels"] - ref[key]["pixels"],
        }
    return d


def main(argv):
    ap = argparse.ArgumentParser()
    ap.add_argument("png", nargs="?")
    ap.add_argument("--shot")
    ap.add_argument("--ref")
    ap.add_argument("--design", nargs=2)
    ap.add_argument("--layout")
    a = ap.parse_args(argv)
    shot_path = a.shot or a.png
    if not shot_path:
        ap.error("need a shot png (positional or --shot)")
    rects = None
    if a.layout:
        canvas, rects = load_layout(a.layout)
        design = (float(canvas[0]), float(canvas[1]))
        if a.design and (float(a.design[0]), float(a.design[1])) != design:
            raise SystemExit(
                f"--design {a.design} contradicts layout {a.layout} {design}"
            )
    elif a.design:
        design = (float(a.design[0]), float(a.design[1]))
    else:
        design = (1080.0, 1290.0)
    shot = measure(shot_path, design, rects)
    if a.ref:
        ref = measure(a.ref, design, rects)
        shot["ref_path"] = a.ref
        shot["ref"] = {
            "frame": ref["frame"],
            "kx": ref["kx"],
            "ky": ref["ky"],
            "title": ref["title"],
            "slot": ref["slot"],
            "bottom": ref["bottom"],
        }
        shot["delta"] = delta(ref, shot)
    print(json.dumps(shot, indent=1))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
