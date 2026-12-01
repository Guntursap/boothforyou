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
import math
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


def slot_aabb(rect, rotation=0.0, radius=None):
    """Axis-aligned bounds of the drawn (rotated, rounded) slot rect."""
    x0, y0, x1, y1 = rect
    w, h = x1 - x0, y1 - y0
    if w <= 0 or h <= 0:
        return tuple(rect)
    if radius is None:
        radius = 0.066 * min(w, h)
    radius = min(radius, min(w, h) / 2)
    t = math.radians(rotation or 0.0)
    c, s = abs(math.cos(t)), abs(math.sin(t))
    hw, hh = w / 2, h / 2
    aw = (hw - radius) * c + (hh - radius) * s + radius
    ah = (hw - radius) * s + (hh - radius) * c + radius
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    return (cx - aw, cy - ah, cx + aw, cy + ah)


def _ring_points(w, h, r, step=2.0):
    """Points on the outer rounded-rect path, centred on the origin."""
    hw, hh = w / 2, h / 2
    r = max(0.0, min(r, min(hw, hh) - 0.5))
    pts = []

    def ln(ax, ay, bx, by):
        n = max(2, int(math.hypot(bx - ax, by - ay) / step) + 1)
        for i in range(n + 1):
            t = i / n
            pts.append((ax + (bx - ax) * t, ay + (by - ay) * t))

    def arc(cx, cy, r, a0, a1):
        n = max(2, int(abs(a1 - a0) * r / step) + 1)
        for i in range(n + 1):
            t = i / n
            a = a0 + (a1 - a0) * t
            pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))

    x0, y0, x1, y1 = -hw, -hh, hw, hh
    ln(x0 + r, y0, x1 - r, y0)
    arc(x1 - r, y0 + r, r, -math.pi / 2, 0)
    ln(x1, y0 + r, x1, y1 - r)
    arc(x1 - r, y1 - r, r, 0, math.pi / 2)
    ln(x1 - r, y1, x0 + r, y1)
    arc(x0 + r, y1 - r, r, math.pi / 2, math.pi)
    ln(x0, y1 - r, x0, y0 + r)
    arc(x0 + r, y0 + r, r, math.pi, 1.5 * math.pi)
    return pts


def _ring_score(mask, rect, rotation, radius):
    x0, y0, x1, y1 = rect
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    pts = _ring_points(x1 - x0, y1 - y0, radius)
    t = math.radians(rotation or 0.0)
    c, s = math.cos(t), math.sin(t)
    import numpy as np
    arr = np.asarray(pts)
    fx = cx + arr[:, 0] * c - arr[:, 1] * s
    fy = cy + arr[:, 0] * s + arr[:, 1] * c
    inside = ((fx >= 0) & (fx < mask.shape[1]) &
              (fy >= 0) & (fy < mask.shape[0]))
    xs = np.clip(fx.round().astype(int), 0, mask.shape[1] - 1)
    ys = np.clip(fy.round().astype(int), 0, mask.shape[0] - 1)
    hits = mask[ys, xs] & inside
    return float(hits.mean())


def ring_search(rgb, frame, design, seeds, span=36, step=6, dil=3,
                scan_radius=True):
    """Locate each slot's cream ring in a merged/split collage blob.

    `seeds` are (rect, rotation, radius) from the current model. The score
    is the share of the drawn ring path covered by cream in the capture;
    search covers +/-`span` design units and 0.90..1.10 scale. When an
    authored radius is large and the seed scores badly, the corner radius
    is swept too (Capsule authors half the width but the original draws a
    rounded rect). Returns outer AABBs, measured stroke thickness, the
    chosen radius and the score.
    """
    import numpy as np
    from PIL import Image
    x0, y0, x1, y1 = frame
    sub = rgb[y0:y1 + 1, x0:x1 + 1]
    cream = (np.abs(sub - CREAM).max(axis=2) < CREAM_TOL).astype(np.uint8)
    cream = cream * 255
    im = Image.fromarray(cream).resize(
        (int(design[0]), int(design[1])), Image.NEAREST)
    mask = np.asarray(im) > 128
    dil_mask = mask.copy()
    for dy in range(-dil, dil + 1):
        for dx in range(-dil, dil + 1):
            dil_mask |= np.roll(np.roll(mask, dy, 0), dx, 1)

    def sweep(seed_rect, r_radius, fine=False, span=span, step=step):
        a0, b0, a1, b1 = seed_rect
        cx, cy = (a0 + a1) / 2, (b0 + b1) / 2
        w, h = a1 - a0, b1 - b0
        if fine:
            scales = (0.985, 0.995, 1.0, 1.005, 1.015)
            offs = (-4, -2, 0, 2, 4)
        else:
            scales = (0.90, 0.94, 0.97, 1.0, 1.03, 1.06, 1.10)
            offs = range(-span, span + 1, step)
        best = (-1.0, tuple(seed_rect))
        for sc in scales:
            for dx in offs:
                for dy in offs:
                    bx = cx - w * sc / 2 + dx
                    by = cy - h * sc / 2 + dy
                    rr = (bx, by, bx + w * sc, by + h * sc)
                    v = _ring_score(dil_mask, rr, rot, r_radius * sc)
                    if v > best[0]:
                        best = (v, rr)
        return best

    out = []
    for rect, rot, radius in seeds:
        w0 = rect[2] - rect[0]
        h0 = rect[3] - rect[1]
        best = sweep(rect, radius)
        bx = best[1]
        hugging = (bx[0] < 0.01 * design[0] or bx[1] < 0.01 * design[1]
                   or bx[2] > 0.99 * design[0]
                   or bx[3] > 0.99 * design[1])
        if best[0] < 0.45 or hugging:
            # A slot whose authored rect sits near the canvas edge can
            # latch onto a decorative frame; look further before accepting.
            wide = sweep(rect, radius, span=100, step=10)
            if wide[0] > best[0]:
                best = wide
        if best[0] < 0.45:
            # Authored slot size can be far off (template rect measured on
            # a decorative frame); try a wider size range too.
            for sc in (0.55, 0.7, 0.85, 1.0, 1.15):
                rr2 = (rect[0] + (rect[2] - rect[0]) * (1 - sc) / 2,
                       rect[1] + (rect[3] - rect[1]) * (1 - sc) / 2,
                       rect[2] - (rect[2] - rect[0]) * (1 - sc) / 2,
                       rect[3] - (rect[3] - rect[1]) * (1 - sc) / 2)
                wide = sweep(rr2, radius * sc, span=100, step=12)
                if wide[0] > best[0]:
                    best = wide
        chosen = radius
        if (scan_radius and radius > 0.2 * min(w0, h0)
                and best[0] < 0.5):
            for rf in (0.25, 0.35, 0.45, 0.6, 0.75, 0.9, 1.0):
                cand = sweep(rect, radius * rf)
                cand = sweep(cand[1], radius * rf, fine=True)
                if cand[0] > best[0]:
                    best = cand
                    chosen = radius * rf
        fine = sweep(best[1], chosen, fine=True)
        if fine[0] >= best[0]:
            best = fine
        score, rrect = best
        if score < 0.30:
            out.append(None)
            continue
        out.append({
            "bbox": slot_aabb(rrect, rot, chosen),
            "rect": rrect,
            "radius": chosen,
            "pixels": 0,
            "thickness": _ring_thickness(mask, rrect, rot, chosen),
            "source": "ringfit",
            "score": round(score, 3),
        })
    return out


def _ring_chroma(sub):
    """Cream pixels, including cream blended toward the canvas background.

    Some layouts draw the slot ring at ~0.55-0.8 alpha, so the strict
    CREAM distance misses it. A pixel counts when it lies within a few
    units of the line from the maroon canvas background to CREAM with
    alpha >= 0.5.
    """
    bg = np.array([122.0, 31.0, 43.0])
    d = np.array([255.0, 241.0, 220.0]) - bg
    p = sub.astype(float)
    a = ((p - bg) @ d) / float(d @ d)
    resid = np.linalg.norm(p - (bg + a[..., None] * d), axis=2)
    return (a >= 0.5) & (resid < 12)


def cream_mask(rgb, frame, design, dil=2, loose=False):
    """Cream mask at one pixel per design unit, dilated by `dil`."""
    import numpy as np
    from PIL import Image
    x0, y0, x1, y1 = frame
    sub = rgb[y0:y1 + 1, x0:x1 + 1]
    if loose:
        cream = _ring_chroma(sub).astype(np.uint8)
    else:
        cream = (np.abs(sub - CREAM).max(axis=2) < CREAM_TOL).astype(np.uint8)
    im = Image.fromarray(cream * 255).resize(
        (int(design[0]), int(design[1])), Image.NEAREST)
    mask = np.asarray(im) > 128
    out = mask.copy()
    for dy in range(-dil, dil + 1):
        for dx in range(-dil, dil + 1):
            out |= np.roll(np.roll(mask, dy, 0), dx, 1)
    return out


def edge_scan(rgb, frame, design, rect, span_x=14, span_y=14, cov_min=0.45,
              loose=False):
    """Refine one slot's four edges by cream coverage along each edge.

    Seeds come from a model rect; each edge slides along its normal within
    +/-span and the best-coverage line (middle 60% of the edge) wins. This
    reads the capture directly and never traces a whole ring, so touching
    or decor-occluded rings cannot drag a corner somewhere else. Returns
    the refined rect plus per-edge coverage; an edge below `cov_min` keeps
    its seed coordinate and is reported as unmeasured.
    """
    mask = cream_mask(rgb, frame, design, dil=1, loose=loose)
    hgt, wid = mask.shape
    x0, y0, x1, y1 = rect
    w, h = x1 - x0, y1 - y0

    def _best(arr):
        if arr is None:
            return 0.0
        n = len(arr)
        if n == 0:
            return 0.0
        # Decor sits in the middle of an edge (turkey, date pill), so the
        # middle band alone can read zero on a perfect ring. Take the best
        # of the three sub-bands; a perpendicular neighbour ring can only
        # contribute a handful of points and cannot pass cov_min.
        best = 0.0
        for a, b in ((0.10, 0.44), (0.56, 0.90), (0.10, 0.90)):
            lo = int(round(n * a))
            hi = max(lo + 1, int(round(n * b)))
            v = float(arr[lo:hi].mean())
            if v > best:
                best = v
        return best

    def cov_h(y, xa, xb):
        yy = int(round(y))
        if not 0 <= yy < hgt:
            return 0.0
        xs = np.arange(int(round(xa)), int(round(xb)) + 1)
        xs = xs[(xs >= 0) & (xs < wid)]
        if len(xs) == 0:
            return 0.0
        return _best(mask[yy, xs])

    def cov_v(x, ya, yb):
        xx = int(round(x))
        if not 0 <= xx < wid:
            return 0.0
        ys = np.arange(int(round(ya)), int(round(yb)) + 1)
        ys = ys[(ys >= 0) & (ys < hgt)]
        if len(ys) == 0:
            return 0.0
        return _best(mask[ys, xx])

    xa, xb = x0 + 0.2 * w, x1 - 0.2 * w
    ya, yb = y0 + 0.2 * h, y1 - 0.2 * h
    def slide(seed, cov, lo, hi):
        # Nearest offset wins ties: a neighbouring ring 12 units away can
        # also read 1.0 coverage in a dense grid, and taking the first
        # maximum would slide every shared edge onto the slot next door.
        best = (-1.0, seed)
        for off in sorted(np.arange(-lo, hi + 0.001, 1.0), key=abs):
            v = cov(seed + off)
            if v > best[0] + 1e-6:
                best = (v, seed + off)
        return best
    ct, yt = slide(y0, lambda y: cov_h(y, xa, xb), span_y, span_y)
    cb, yb2 = slide(y1, lambda y: cov_h(y, xa, xb), span_y, span_y)
    cl, xl = slide(x0, lambda x: cov_v(x, ya, yb), span_x, span_x)
    cr, xr = slide(x1, lambda x: cov_v(x, ya, yb), span_x, span_x)
    ok = [ct >= cov_min, cr >= cov_min, cb >= cov_min, cl >= cov_min]
    out = [xl if ok[3] else x0, yt if ok[0] else y0,
           xr if ok[1] else x1, yb2 if ok[2] else y1]
    return {"rect": tuple(out), "cov": (round(ct, 2), round(cr, 2),
                                        round(cb, 2), round(cl, 2)),
            "ok": ok}


def line_positions(mask, axis, th=0.12):
    """Cream line runs: (start, end) pixel columns (axis 0) or rows (axis 1)."""
    prof = mask.mean(axis=axis)
    out = []
    start = None
    for i, v in enumerate(prof):
        if v >= th and start is None:
            start = i
        elif v < th and start is not None:
            out.append((start, i - 1))
            start = None
    if start is not None:
        out.append((start, len(prof) - 1))
    return out


def refine_by_lines(rgb, frame, design, rect, span=120, th=0.12, loose=True):
    """Snap each rect edge to the nearest cream ring line.

    Ring lines run the full slot edge, so decor covering a middle section
    does not hide them. Used for layouts whose ring boxes merge or get
    split by the title/turkey; a seed more than `span` away is left alone.
    """
    mask = cream_mask(rgb, frame, design, dil=1, loose=loose)
    vs = line_positions(mask, 0, th)
    hs = line_positions(mask, 1, th)
    x0, y0, x1, y1 = rect

    def near(runs, v, take_end, span=span):
        best = None
        for (a, b) in runs:
            c = b if take_end else a
            d = abs(c - v)
            if d <= span and (best is None or d < best[0]):
                best = (d, float(c))
        return None if best is None else best[1]

    nx0 = near(vs, x0, False)
    nx1 = near(vs, x1, True)
    ny0 = near(hs, y0, False)
    ny1 = near(hs, y1, True)
    out = [nx0 if nx0 is not None else x0,
           ny0 if ny0 is not None else y0,
           nx1 if nx1 is not None else x1,
           ny1 if ny1 is not None else y1]
    return {"rect": tuple(out),
            "found": (nx0 is not None, ny0 is not None,
                      nx1 is not None, ny1 is not None)}


def edge_coverage(mask, box, radius=0.0):
    """Cream presence along each edge: (top, right, bottom, left)."""
    import numpy as np
    x0, y0, x1, y1 = box
    r = min(radius, (x1 - x0) / 2 - 1, (y1 - y0) / 2 - 1)
    r = max(0.0, r)

    def cov(pts):
        arr = np.asarray(pts)
        xs = np.clip(arr[:, 0].round().astype(int), 0, mask.shape[1] - 1)
        ys = np.clip(arr[:, 1].round().astype(int), 0, mask.shape[0] - 1)
        return float(mask[ys, xs].mean())

    def line(ax, ay, bx, by, n=24):
        return [(ax + (bx - ax) * i / n, ay + (by - ay) * i / n)
                for i in range(n + 1)]

    return (
        cov(line(x0 + r, y0, x1 - r, y0)),
        cov(line(x1, y0 + r, x1, y1 - r)),
        cov(line(x0 + r, y1, x1 - r, y1)),
        cov(line(x0, y0 + r, x0, y1 - r)),
    )


def _ring_thickness(mask, rect, rotation, radius):
    """Cream band width at the four edge midpoints, median in design units."""
    import numpy as np
    cx, cy = (rect[0] + rect[2]) / 2, (rect[1] + rect[3]) / 2
    w, h = rect[2] - rect[0], rect[3] - rect[1]
    t = math.radians(rotation or 0.0)
    c, s = math.cos(t), math.sin(t)
    edges = [((0, -h / 2), (0, -1)), ((w / 2, 0), (1, 0)),
             ((0, h / 2), (0, 1)), ((-w / 2, 0), (-1, 0))]
    runs = []
    for (ax, ay), (nx, ny) in edges:
        # translate to edge midpoint, rotate the normal
        mx = cx + ax * c - ay * s
        my = cy + ax * s + ay * c
        dx = nx * c - ny * s
        dy = nx * s + ny * c
        hits = 0
        for k in range(-3, 4):
            x = int(round(mx + dx * k))
            y = int(round(my + dy * k))
            if 0 <= y < mask.shape[0] and 0 <= x < mask.shape[1] and mask[y, x]:
                hits += 1
        runs.append(hits)
    runs.sort()
    return float(runs[len(runs) // 2])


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
        fit = layout.get("bandFit", 0.845)
        k = fit * body_h / (group_bottom - group_top)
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
            anchor = layout.get(
                "anchorY", 0.176 * min(canvas_h, canvas_w * 2))
            y = anchor + (s["y"] - group_top) * k
            h = s["height"] * k
            radius = s.get("cornerRadius", 0)
            if radius * 2 >= s["width"] - 0.5 and radius * 2 >= s["height"] - 0.5:
                d = min(w, h)
                x = s["x"] + s["width"] / 2 - d / 2
                y = y + h / 2 - d / 2
                w = d
                h = d
        stroke = (win.get("width", 0) + win.get("rimWidth", 0)) * min(w, h) + 1.0
        rad = s.get("cornerRadius") or 0.066 * min(w, h)
        out.append({
            "rect": (x, y, x + w, y + h),
            "aabb": slot_aabb((x, y, x + w, y + h),
                              s.get("rotation", 0) or 0, rad),
            "thickness": stroke,
            "radius": rad,
        })
    return out


def load_layout(layout_id, skin_id="happy_thanksgiving"):
    """Design size and mapped slot rects for one catalogue layout."""
    templates = json.load(
        open(os.path.join(ROOT, "assets/templates/templates.json"))
    )["templates"]
    layout = next(t for t in templates if t["id"] == layout_id)
    skins = json.load(
        open(os.path.join(ROOT, "assets/templates/skins/themes.json"))
    )["skins"]
    skin = next(s for s in skins if s["id"] == skin_id)
    canvas = (layout["canvas"]["width"], layout["canvas"]["height"])
    rects = [s["rect"] for s in mapped_slots(layout, skin)]
    return canvas, rects


def ref_frames(rgb, frame, kx, ky, min_w_frac=0.25, min_h_frac=0.10,
               fill_max=0.35, loose=False, merge=True):
    """Slot frames found on the capture itself, no layout rects involved.

    Cream components are labelled and the frame-sized ones merged into
    groups (a turkey or a slot crossing the frame splits it into arcs whose
    union is still the frame box). Returns outer boxes in design units,
    sorted top-to-bottom then left-to-right.
    """
    x0, y0, x1, y1 = frame
    sub = rgb[y0:y1 + 1, x0:x1 + 1]
    cream = (_ring_chroma(sub) if loose
             else np.abs(sub - CREAM).max(axis=2) < CREAM_TOL)
    # A one-pixel frame (strips render the canvas ~200 px wide) breaks into
    # dashes; dilating by one closes the gaps before labelling.
    cream = cream | np.roll(cream, 1, axis=0) | np.roll(cream, -1, axis=0) \
        | np.roll(cream, 1, axis=1) | np.roll(cream, -1, axis=1)
    hgt, wid = cream.shape
    boxes = []
    for area, cx0, cy0, cx1, cy1 in label(cream):
        bw, bh = cx1 - cx0 + 1, cy1 - cy0 + 1
        fill = area / max(bw * bh, 1)
        if bw < min_w_frac * wid or bh < min_h_frac * hgt:
            continue
        if fill > fill_max:
            continue
        boxes.append([cx0, cy0, cx1, cy1])
    merged = []
    if not merge:
        merged = sorted(boxes)
    for b in ([] if not merge else sorted(boxes)):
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
