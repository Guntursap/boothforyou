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
import math
import os
import statistics
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np  # noqa: E402
import canvas_bbox as cb  # noqa: E402

ROOT = cb.ROOT
SKIN_ID = "happy_thanksgiving"
SEEDED_EDGE = {"grid_frame_8", "grid_nine_9", "grid_sixteen_16",
               "landscape_hero_3", "strip_hero_4",
               "strip_round_4", "strip_twin_6"}

# ref_thanksgiving filename -> layout id (from check_coverage.py)
REF_ALIAS = {
    "duo": "strip_duo_2", "bubble_duo": "strip_duo_round_2",
    "bubble_four": "strip_round_4",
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
        if base in JUNK or any(
                len(base) > len(j) and base.startswith(j)
                and (base[len(j)].isdigit() or base[len(j)] == "_")
                for j in JUNK):
            continue
        lid = REF_ALIAS.get(base, base)
        out.setdefault(lid, os.path.join(directory, name))
    return out


def our_slots(layout, skin):
    return cb.mapped_slots(layout, skin)


def _round_fix(measured, layout):
    """Infer the clipped side of a circle's component box.

    A circle clip is a square; decor or the date pill can cut one side of
    the component box. Take the readable extent as the diameter and anchor
    it at the readable corner, matching how `_solve_absolute` stores
    circles.
    """
    for i, m in enumerate(measured):
        if m is None or "rect" in m:
            continue
        s = layout["slots"][i]
        r = s.get("cornerRadius", 0) or 0
        if not (r and r * 2 >= s["width"] - 0.5
                and r * 2 >= s["height"] - 0.5):
            continue
        b = m["bbox"]
        d = max(b[2] - b[0], b[3] - b[1])
        if abs((b[2] - b[0]) - (b[3] - b[1])) > 2:
            m["bbox"] = (b[0], b[1], b[0] + d, b[1] + d)
            m["inferred"] = True
    return measured


def _measure_with(a, path, layout, ours, frame):
    """Per-slot boxes on one capture, using one canvas frame.

    Prefers boxes found on the image itself (`ref_frames`: cream rings, no
    layout rects involved) when their count equals the slot count; for a
    collage whose rings merge into one blob it locates each rotated ring
    with `ring_search`; otherwise it falls back to rays started inside each
    mapped rect. The independent paths matter because a rect-anchored
    search cannot correct a rect that is far off, and fitting against it is
    circular.

    The model side of every comparison is the rotation-aware AABB
    (`aabb`), because the reference draws tilted slot chrome.
    """
    design = (layout["canvas"]["width"], layout["canvas"]["height"])
    rects = [o["rect"] for o in ours]
    if layout["id"] in SEEDED_EDGE:
        # Rings here are translucent and touch their neighbours or decor, so
        # the whole-ring paths drift; slide each edge along its normal over
        # a small window and keep the coordinate only when the cream band is
        # actually there.
        out = []
        for o in ours:
            r = cb.refine_by_lines(a, frame, design, o["rect"])
            # A fully occluded edge (a circle's bottom under the turkey)
            # keeps its seed coordinate; the other three edges still
            # place the slot.
            if sum(r["found"]) < 3:
                out.append(None)
            else:
                out.append({
                    "bbox": r["rect"], "pixels": 0, "thickness": 0.0,
                    "source": "lines",
                    "score": 1.0 if all(r["found"]) else 0.5})
        return out
    boxes_m = [o.get("aabb", o["rect"]) for o in ours]
    x0, y0, x1, y1 = frame
    kx = design[0] / (x1 - x0 + 1)
    ky = design[1] / (y1 - y0 + 1)
    try:
        boxes = cb.ref_frames(a, frame, kx, ky)
    except SystemExit:
        boxes = []
    if len(boxes) == len(rects):
        out = []
        used = set()
        ok = True
        for mine in boxes_m:
            cx = (mine[0] + mine[2]) / 2
            cy = (mine[1] + mine[3]) / 2
            best = None
            for j, box in enumerate(boxes):
                if j in used:
                    continue
                bx = (box[0] + box[2]) / 2
                by = (box[1] + box[3]) / 2
                if not (mine[0] - 0.3 * design[0] <= bx
                        <= mine[2] + 0.3 * design[0]
                        and mine[1] - 0.3 * design[1] <= by
                        <= mine[3] + 0.3 * design[1]):
                    continue
                d = math.hypot(bx - cx, by - cy)
                if best is None or d < best[0]:
                    best = (d, j)
            if best is None:
                ok = False
                break
            used.add(best[1])
            box = boxes[best[1]]
            out.append({
                "bbox": box,
                "pixels": 0,
                "thickness": round(min(
                    box[2] - box[0], box[3] - box[1]) * 0.0 + 0, 1),
                "source": "frames",
            })
        if ok:
            # A split/fused component can still be the "one box per slot"
            # the count check wants; only trust it when every edge sits
            # near the model.
            consistent = True
            for o, m in zip(ours, out):
                a2 = o.get("aabb", o["rect"])
                b2 = m["bbox"]
                if (abs(b2[0] - a2[0]) > 0.15 * design[0] or
                        abs(b2[2] - a2[2]) > 0.15 * design[0] or
                        abs(b2[1] - a2[1]) > 0.15 * design[1] or
                        abs(b2[3] - a2[3]) > 0.15 * design[1]):
                    consistent = False
                    break
            if consistent:
                return _round_fix(out, layout)
    # Merged, split or missing rings: locate each ring on the image itself.
    seeds = [(o["rect"], layout["slots"][i].get("rotation", 0) or 0,
              o.get("radius") or 0.066 * min(
                  o["rect"][2] - o["rect"][0],
                  o["rect"][3] - o["rect"][1]))
             for i, o in enumerate(ours)]
    found = cb.ring_search(a, frame, design, seeds)
    if found and all(f is not None for f in found):
        return _round_fix(found, layout)
    sub = a[y0:y1 + 1, x0:x1 + 1]
    cream = np.abs(sub - cb.CREAM).max(axis=2) < cb.CREAM_TOL
    out = []
    for r in rects:
        e = cb._frame_edges(cream, r, kx, ky)
        if e is not None:
            e["source"] = "rays"
        out.append(e)
    return _round_fix(out, layout)


def measure_ref(path, layout, ours, frame=None):
    """Measure one capture; retry with a rect-free frame when needed.

    The rect-cross-checked frame can be dragged to a wrong region when the
    layout's authored rects sit on a decorative frame (grid_frame_8), and
    then every ring score collapses. When the first pass is incomplete or
    scores poorly, redo it with the plain aspect-matched frame and keep
    the better result.
    """
    a = cb.load(path)
    design = (layout["canvas"]["width"], layout["canvas"]["height"])
    if frame is not None:
        return _measure_with(a, path, layout, ours, frame)
    rects = [o["rect"] for o in ours]
    first = _measure_with(a, path, layout, ours,
                          cb.frame_rect(a, design, rects))

    def score_of(res):
        nones = sum(1 for m in res if m is None)
        vals = [m.get("score", 1.0) for m in res if m is not None]
        if not vals:
            return (-nones, 0.0, 0.0)
        return (-nones, min(vals), sum(vals) / len(vals))

    first_s = score_of(first)
    if first_s[0] == 0 and first_s[1] >= 0.35:
        return first
    try:
        plain = cb.frame_rect(a, design)
    except SystemExit:
        return first
    second = _measure_with(a, path, layout, ours, plain)
    return second if score_of(second) > first_s else first


def _layout_scale(layout, skin):
    """Rendered scale `k` and anchor for a band-mapped layout (Dart mirror)."""
    w = layout["canvas"]["width"]
    h = layout["canvas"]["height"]
    bands = skin.get("bands") or {}
    design_h = bands.get("designHeight", h)
    dyy = h / design_h if design_h else 1.0
    body_h = h - bands.get("header", 0) - bands.get("footer", 0) * dyy
    slots = layout["slots"]
    group_top = min(s["y"] for s in slots)
    group_bottom = max(s["y"] + s["height"] for s in slots)
    k = body_h / h if h else 1.0
    if group_bottom > group_top:
        k = layout.get("bandFit", 0.845) * body_h / (group_bottom - group_top)
        if k > 1.0:
            k = 1.0
    return k, layout.get("anchorY", 0.176 * min(h, w * 2))


def _is_round(slot):
    r = slot.get("cornerRadius", 0) or 0
    return r * 2 >= slot["width"] - 0.5 and r * 2 >= slot["height"] - 0.5


def _frames_ready(measured, design):
    """Every slot measured on the image itself, at a plausible size.

    Rect-anchored rays cannot move a rect that is far off, so fitting them
    is circular; the ring search scores the drawn path against the image
    (seeded by the rect, but not following its edges), so it also feeds a
    fit.
    """
    w, h = design
    for m in measured:
        if m is None or m.get("source") not in ("frames", "ringfit"):
            return False
        if m.get("score", 1.0) < 0.30:
            return False
        b = m["bbox"]
        if not (0.2 * w < b[2] - b[0] <= 1.02 * w):
            return False
        if not (0.08 * h < b[3] - b[1] <= 1.02 * h):
            return False
    return True


def _fit_band(layout, skin, measured):
    """Band share that makes the rendered group span equal the capture.

    Slot y/height are never rewritten: the reference scales the authored
    group uniformly, so one measured scale (`k = refSpan / authoredSpan`)
    reproduces every edge. Storing it as `bandFit = refSpan / bodyH`
    leaves the layout's own proportions intact, and a non-uniform capture
    shows up as a residual in the audit instead of being baked into the
    data.
    """
    slots = layout["slots"]
    h = layout["canvas"]["height"]
    bands = skin.get("bands") or {}
    design_h = bands.get("designHeight", h)
    dyy = h / design_h if design_h else 1.0
    body_h = h - bands.get("header", 0) - bands.get("footer", 0) * dyy
    authored_span = (max(s["y"] + s["height"] for s in slots) -
                     min(s["y"] for s in slots))
    y0 = [m["bbox"][1] for m in measured]
    y1 = [m["bbox"][3] for m in measured]
    ref_span = max(y1) - min(y0)
    if (body_h <= 0 or authored_span <= 0 or ref_span <= 0.15 * h or
            ref_span > body_h + 1):
        return None
    return round(ref_span / body_h, 3)


def _measure_current(layout, skin, path):
    ours = cb.mapped_slots(layout, skin)
    m = measure_ref(path, layout, ours)
    w = layout["canvas"]["width"]
    h = layout["canvas"]["height"]
    if len(m) != len(layout["slots"]) or not _frames_ready(m, (w, h)):
        return None
    return ours, m


def _worst_y(ours, measured):
    return max(max(abs(mm["bbox"][1] - o.get("aabb", o["rect"])[1]),
                   abs(mm["bbox"][3] - o.get("aabb", o["rect"])[3]))
               for o, mm in zip(ours, measured))


def _consistent(ours, measured, w, h, lim=0.15):
    """Every measured box must sit within `lim` of the slot on all edges.

    Guards against a cream component that is only part of the frame (the
    story captures split on right-hand decor) being fitted as the slot.
    """
    for o, mm in zip(ours, measured):
        r, b = o.get("aabb", o["rect"]), mm["bbox"]
        if (abs(b[0] - r[0]) > lim * w or abs(b[2] - r[2]) > lim * w or
                abs(b[1] - r[1]) > lim * h or abs(b[3] - r[3]) > lim * h):
            return False
    return True


def _rect_from_box(box, rotation, radius):
    """Invert a rotated slot AABB back to its unrotated rect."""
    x0, y0, x1, y1 = box
    rot = rotation or 0.0
    if rot == 0:
        return (x0, y0, x1, y1)
    t = math.radians(rot)
    c, s = abs(math.cos(t)), abs(math.sin(t))
    det = c * c - s * s
    if det < 0.2:
        return None
    aw, ah = (x1 - x0) / 2, (y1 - y0) / 2
    a, b = aw - radius, ah - radius
    u = (a * c - b * s) / det
    v = (b * c - a * s) / det
    w, h = 2 * (u + radius), 2 * (v + radius)
    if w <= 0 or h <= 0:
        return None
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    return (cx - w / 2, cy - h / 2, cx + w / 2, cy + h / 2)


def _solve_absolute(layout, skin, path, iters=5, tol=3.0):
    """Place a collage's slots exactly where their rings are.

    Used for collages (groups drawn inside the canvas by design, rings
    overlapping) and for layouts whose slots are tilted (a rotated AABB
    cannot be fitted with independent x/width data). Writes absolute
    rects, the measured `anchorY` and the `bandFit` that makes the band
    scale 1. The ring search is seeded by the current rect, so iterate
    until a fresh measurement agrees.
    """
    slots = layout["slots"]
    w = layout["canvas"]["width"]
    h = layout["canvas"]["height"]
    bands = skin.get("bands") or {}
    design_h = bands.get("designHeight", h)
    dyy = h / design_h if design_h else 1.0
    body_h = h - bands.get("header", 0) - bands.get("footer", 0) * dyy
    before = [(s.get("x"), s.get("y"), s.get("width"), s.get("height"),
               s.get("cornerRadius")) for s in slots]
    old_anchor = layout.get("anchorY")
    old_band = layout.get("bandFit")

    def revert():
        for s, (x, y, ww, hh, cr) in zip(slots, before):
            s["x"], s["y"], s["width"], s["height"] = x, y, ww, hh
            if cr is None:
                s.pop("cornerRadius", None)
            else:
                s["cornerRadius"] = cr
        if old_anchor is None:
            layout.pop("anchorY", None)
        else:
            layout["anchorY"] = old_anchor
        if old_band is None:
            layout.pop("bandFit", None)
        else:
            layout["bandFit"] = old_band

    edits = []
    worst = 1e9
    frame = cb.frame_rect(cb.load(path), (w, h),
                          [o["rect"] for o in cb.mapped_slots(layout, skin)])
    for _ in range(iters):
        ours = cb.mapped_slots(layout, skin)
        measured = measure_ref(path, layout, ours, frame=frame)
        if len(measured) != len(slots) or any(m is None for m in measured):
            revert()
            return None, "ring measurement incomplete"
        news = []
        radii = []
        for s, o, m in zip(slots, ours, measured):
            rot = s.get("rotation", 0) or 0
            r = o.get("radius") or 0.066 * min(
                o["rect"][2] - o["rect"][0], o["rect"][3] - o["rect"][1])
            if m.get("source") == "ringfit":
                rect = m["rect"]
            elif m.get("source") == "frames":
                a = o.get("aabb", o["rect"])
                if (abs(m["bbox"][0] - a[0]) > 0.15 * w or
                        abs(m["bbox"][2] - a[2]) > 0.15 * w or
                        abs(m["bbox"][1] - a[1]) > 0.15 * h or
                        abs(m["bbox"][3] - a[3]) > 0.15 * h):
                    revert()
                    return None, "measured box is not the slot"
                rect = _rect_from_box(m["bbox"], rot, r)
            else:
                revert()
                return None, "measurement is rect-anchored"
            if rect is None:
                revert()
                return None, "AABB inversion failed"
            if _is_round(s):
                # A circle clip is square; a broken arc yields a lopsided
                # component box, so take the readable extent as diameter.
                bx0, by0, bx1, by1 = rect
                d = max(bx1 - bx0, by1 - by0)
                rect = (bx0, by0, bx0 + d, by0 + d)
            x0, y0, x1, y1 = rect
            if (x1 - x0 <= 0.08 * w or y1 - y0 <= 0.08 * h or
                    x0 < -3 or y0 < -3 or x1 > w + 3 or y1 > h + 3):
                revert()
                return None, "solved rect out of bounds"
            news.append(rect)
            if (m.get("source") == "ringfit" and m.get("radius")
                    and (s.get("cornerRadius") or 0) > 0):
                radii.append(round(m["radius"], 1))
            else:
                radii.append(None)
        span = max(r[3] for r in news) - min(r[1] for r in news)
        if body_h <= 0 or span <= 0 or span > body_h + 1:
            revert()
            return None, "group does not fit the band"
        anchor = round(min(r[1] for r in news), 1)
        band = round(span / body_h, 3)
        for i, (s, rect) in enumerate(zip(slots, news)):
            x0, y0, x1, y1 = rect
            if radii[i] is not None and abs(
                    radii[i] - (s.get("cornerRadius") or 0)) >= 0.5:
                s["cornerRadius"] = radii[i]
            s["x"] = round(x0, 1)
            s["y"] = round(y0, 1)
            s["width"] = round(x1 - x0, 1)
            s["height"] = round(y1 - y0, 1)
        layout["anchorY"], layout["bandFit"] = anchor, band
        # Fresh measurement with the new seeds: fixed point?
        ours2 = cb.mapped_slots(layout, skin)
        again = measure_ref(path, layout, ours2, frame=frame)
        if len(again) != len(slots) or any(m is None for m in again):
            revert()
            return None, "ring measurement incomplete"
        worst = 0.0
        for i, (o, m) in enumerate(zip(ours2, again)):
            a = o.get("aabb", o["rect"])
            b = m["bbox"]
            # A broken arc on a circle clips one side of its component box;
            # do not verify the edges the capture cannot see.
            checks = [0, 1, 2, 3]
            if _is_round(slots[i]):
                d = max(b[2] - b[0], b[3] - b[1])
                if b[2] - b[0] < d - 2:
                    checks = [c for c in checks if c not in (0, 2)]
                if b[3] - b[1] < d - 2:
                    checks = [c for c in checks if c not in (1, 3)]
            for c in checks:
                worst = max(worst, abs(b[c] - a[c]))
        if worst <= tol:
            edits = [f"anchorY {old_anchor}->{anchor}",
                     f"bandFit {old_band}->{band}"]
            for i, (b, s) in enumerate(zip(before, slots)):
                extra = ""
                if abs((s.get("cornerRadius") or 0) - (b[4] or 0)) >= 0.5:
                    extra = f" r{b[4]}->{s.get('cornerRadius')}"
                edits.append(
                    f"slot{i} ({b[0]:g},{b[1]:g},{b[2]:g},{b[3]:g})->"
                    f"({s['x']:g},{s['y']:g},{s['width']:g},{s['height']:g})"
                    f"{extra}")
            return edits, None
    revert()
    return None, f"solve does not settle (residual {worst:.1f})"


def _uniform_groups(slots, measured):
    """Group medians when the reference scales the authored group uniformly.

    Widths must match their authored-size group within 3%; heights may be
    shorter (a covered bottom edge clips the component box) but not taller.
    Returns {authored key: (median_w, median_h)} or None.
    """
    raw = {}
    for s, m in zip(slots, measured):
        if m is None:
            return None
        key = (round(float(s["width"])), round(float(s["height"])))
        b = m["bbox"]
        raw.setdefault(key, []).append((b[2] - b[0], b[3] - b[1]))
    out = {}
    for key, vals in raw.items():
        mw = statistics.median(v[0] for v in vals)
        mh = statistics.median(v[1] for v in vals)
        if mw <= 0 or mh <= 0:
            return None
        for w, h in vals:
            if abs(w - mw) > 0.06 * mw or h > 1.03 * mh:
                return None
        out[key] = (mw, mh)
    return out


def _solve_uniform(layout, skin, path, iters=3, tol=3.0):
    """Write a uniformly scaled layout, snapping clipped slot heights.

    Same-size slots take their group's median width/height, so a ring cut by
    decor cannot shorten its slot; x/y come from the measured boxes.
    """
    slots = layout["slots"]
    w = layout["canvas"]["width"]
    h = layout["canvas"]["height"]
    bands = skin.get("bands") or {}
    design_h = bands.get("designHeight", h)
    dyy = h / design_h if design_h else 1.0
    body_h = h - bands.get("header", 0) - bands.get("footer", 0) * dyy
    frame = cb.frame_rect(cb.load(path), (w, h),
                          [o["rect"] for o in cb.mapped_slots(layout, skin)])
    before = [(s.get("x"), s.get("y"), s.get("width"), s.get("height"))
              for s in slots]
    old_anchor = layout.get("anchorY")
    old_band = layout.get("bandFit")

    def revert():
        for s, (x, y, ww, hh) in zip(slots, before):
            s["x"], s["y"], s["width"], s["height"] = x, y, ww, hh
        if old_anchor is None:
            layout.pop("anchorY", None)
        else:
            layout["anchorY"] = old_anchor
        if old_band is None:
            layout.pop("bandFit", None)
        else:
            layout["bandFit"] = old_band

    def measure():
        ours = cb.mapped_slots(layout, skin)
        return ours, measure_ref(path, layout, ours, frame=frame)

    for _ in range(iters):
        ours, measured = measure()
        if len(measured) != len(slots) or any(m is None for m in measured):
            revert()
            return None, "ring measurement incomplete"
        groups = _uniform_groups(slots, measured)
        if groups is None:
            revert()
            return None, "sizes are not uniform"
        news = []
        clipped = []
        keys = []
        for s, m in zip(slots, measured):
            if m.get("source") not in ("frames", "ringfit"):
                revert()
                return None, "measurement is rect-anchored"
            key = (round(float(s["width"])), round(float(s["height"])))
            mw, mh = groups[key]
            b = m["bbox"]
            keys.append(key)
            news.append((b[0], b[1], b[0] + mw, b[1] + mh))
            clipped.append((b[3] - b[1]) < 0.9 * mh)
        span = (max(r[3] for r in news) - min(r[1] for r in news))
        if body_h <= 0 or span <= 0 or span > body_h * 1.06:
            revert()
            return None, "group does not fit the band"
        for s, rect in zip(slots, news):
            s["x"] = round(rect[0], 1)
            s["y"] = round(rect[1], 1)
            s["width"] = round(rect[2] - rect[0], 1)
            s["height"] = round(rect[3] - rect[1], 1)
        layout["anchorY"] = round(min(r[1] for r in news), 1)
        layout["bandFit"] = round(span / body_h, 3)
        ours2, again = measure()
        if len(again) != len(slots) or any(m is None for m in again):
            revert()
            return None, "ring measurement incomplete"
        worst = 0.0
        for i, (o, m) in enumerate(zip(ours2, again)):
            a = o.get("aabb", o["rect"])
            b = m["bbox"]
            worst = max(worst, abs(b[0] - a[0]), abs(b[2] - a[2]),
                        abs(b[1] - a[1]))
            fresh_clipped = (b[3] - b[1]) < 0.9 * groups[keys[i]][1]
            if not clipped[i] and not fresh_clipped:
                worst = max(worst, abs(b[3] - a[3]))
        if worst <= tol:
            edits = [f"anchorY {old_anchor}->{layout['anchorY']}",
                     f"bandFit {old_band}->{layout['bandFit']}"]
            for i, (b, s) in enumerate(zip(before, slots)):
                if (abs(s["y"] - b[1]) >= 0.1 or
                        abs(s["height"] - b[3]) >= 0.1 or
                        abs(s["x"] - b[0]) >= 0.1 or
                        abs(s["width"] - b[2]) >= 0.1):
                    edits.append(
                        f"slot{i} ({b[0]:g},{b[1]:g},{b[2]:g},{b[3]:g})->"
                        f"({s['x']:g},{s['y']:g},{s['width']:g},"
                        f"{s['height']:g})")
            return edits, None
    revert()
    return None, "uniform solve does not settle"


def _solve_occluded(layout, skin, path, iters=3, tol=3.0):
    """Fit y/height for an unrotated layout whose edges decor may cover.

    Used when the band fit leaves more than 5 units: the reference's own
    gap/height distribution differs from the authored proportions. Only
    edges with cream along them are believed; a covered bottom edge takes
    the median height of the layout's same-size slots. x/width stay as
    they are (these layouts are x-clean).
    """
    slots = layout["slots"]
    w = layout["canvas"]["width"]
    h = layout["canvas"]["height"]
    bands = skin.get("bands") or {}
    design_h = bands.get("designHeight", h)
    dyy = h / design_h if design_h else 1.0
    body_h = h - bands.get("header", 0) - bands.get("footer", 0) * dyy
    frame = cb.frame_rect(cb.load(path), (w, h),
                          [o["rect"] for o in cb.mapped_slots(layout, skin)])
    mask = cb.cream_mask(cb.load(path), frame, (w, h))
    before = [(s.get("x"), s.get("y"), s.get("width"), s.get("height"))
              for s in slots]
    old_anchor = layout.get("anchorY")
    old_band = layout.get("bandFit")

    def revert():
        for s, (x, y, ww, hh) in zip(slots, before):
            s["x"], s["y"], s["width"], s["height"] = x, y, ww, hh
        if old_anchor is None:
            layout.pop("anchorY", None)
        else:
            layout["anchorY"] = old_anchor
        if old_band is None:
            layout.pop("bandFit", None)
        else:
            layout["bandFit"] = old_band

    def measure():
        ours = cb.mapped_slots(layout, skin)
        return ours, measure_ref(path, layout, ours, frame=frame)

    for _ in range(iters):
        ours, measured = measure()
        if len(measured) != len(slots) or any(m is None for m in measured):
            revert()
            return None, "ring measurement incomplete"
        covs = []
        for o, m in zip(ours, measured):
            if m.get("source") not in ("frames", "ringfit"):
                revert()
                return None, "measurement is rect-anchored"
            r = o.get("radius") or 0.066 * min(
                o["rect"][2] - o["rect"][0], o["rect"][3] - o["rect"][1])
            covs.append(cb.edge_coverage(mask, m["bbox"], r))
        groups = {}
        for s, m, c in zip(slots, measured, covs):
            if c[0] >= 0.6 and c[2] >= 0.6:
                key = (round(float(s["width"]), 1),
                       round(float(s["height"]), 1))
                groups.setdefault(key, []).append(m["bbox"][3] - m["bbox"][1])
        med = {k: statistics.median(v) for k, v in groups.items()}
        ys = []
        hs = []
        for s, o, m, c in zip(slots, ours, measured, covs):
            b = m["bbox"]
            a = o.get("aabb", o["rect"])
            y0 = b[1] if c[0] >= 0.6 else a[1]
            if c[2] >= 0.6:
                hh = b[3] - b[1]
            else:
                key = (round(float(s["width"]), 1),
                       round(float(s["height"]), 1))
                hh = med.get(key, b[3] - b[1])
            if hh <= 0.06 * h:
                revert()
                return None, "occluded solve out of bounds"
            ys.append(y0)
            hs.append(hh)
        span = (max(y + hh for y, hh in zip(ys, hs)) - min(ys))
        if body_h <= 0 or span <= 0 or span > body_h * 1.06:
            revert()
            return None, "group does not fit the band"
        for s, y, hh in zip(slots, ys, hs):
            s["y"] = round(y, 1)
            s["height"] = round(hh, 1)
        layout["anchorY"] = round(min(ys), 1)
        layout["bandFit"] = round(span / body_h, 3)
        ours2, again = measure()
        if len(again) != len(slots) or any(m is None for m in again):
            revert()
            return None, "ring measurement incomplete"
        worst = 0.0
        for i, (o, m) in enumerate(zip(ours2, again)):
            a = o.get("aabb", o["rect"])
            b = m["bbox"]
            if covs[i][0] >= 0.6:
                worst = max(worst, abs(b[1] - a[1]))
            if covs[i][2] >= 0.6:
                worst = max(worst, abs(b[3] - a[3]))
        if worst <= tol:
            edits = [f"anchorY {old_anchor}->{layout['anchorY']}",
                     f"bandFit {old_band}->{layout['bandFit']}"]
            for i, (b, s) in enumerate(zip(before, slots)):
                if (abs(s["y"] - b[1]) >= 0.1 or
                        abs(s["height"] - b[3]) >= 0.1):
                    edits.append(f"slot{i} y {b[1]:g}->{s['y']:g} "
                                 f"h {b[3]:g}->{s['height']:g}")
            return edits, None
    revert()
    return None, "occluded solve does not settle"


def fit_layout(layout, skin, path, modes):
    """Fit one layout in memory. Returns (edits, skip_reason)."""
    slots = layout["slots"]
    w = layout["canvas"]["width"]
    h = layout["canvas"]["height"]
    if not slots:
        return None, "no slots"
    authored = skin.get("slotLayouts")
    if authored and layout["id"] in authored and (skin.get("slots") or []):
        return None, "skin authors this layout's slots"
    if layout["id"] in SEEDED_EDGE:
        return (None, "absolute rects written from the capture; not fitted")
    if layout.get("category") == "collage" and "y" in modes:
        return _solve_absolute(layout, skin, path)
    ours = cb.mapped_slots(layout, skin)
    measured = measure_ref(path, layout, ours)
    if len(measured) != len(slots) or not _frames_ready(measured, (w, h)):
        return None, "measurement is rect-anchored or implausible"
    edits = []
    if "x" in modes:
        fitted = 0
        for i, (s, o, m) in enumerate(zip(slots, ours, measured)):
            if _is_round(s) or (s.get("rotation", 0) or 0) != 0:
                continue
            box = o.get("aabb", o["rect"])
            dx0 = m["bbox"][0] - box[0]
            dx1 = m["bbox"][2] - box[2]
            if abs(dx0) > 0.15 * w or abs(dx1) > 0.15 * w:
                continue
            nx = round(s["x"] + dx0, 1)
            nw = round(s["width"] + dx1 - dx0, 1)
            if abs(nx - s["x"]) < 0.1 and abs(nw - s["width"]) < 0.1:
                continue
            if not (0.1 * w <= nw <= w and -1.0 <= nx and nx + nw <= w + 1.0):
                continue
            edits.append(f"slot{i} x {s['x']:g}->{nx:g} w {s['width']:g}->{nw:g}")
            s["x"], s["width"] = nx, nw
            fitted += 1
        if fitted == 0 and "y" not in modes:
            return None, "x already within 0.1"
    if "y" in modes:
        rotated = [s for s in slots if (s.get("rotation", 0) or 0) != 0]
        round_slots = any(_is_round(s) for s in slots)
        if rotated or round_slots:
            if rotated and len(rotated) != len(slots):
                return (edits or None), "mixed rotation needs the AABB solve"
            # Circles pin their own diameter and tilted chrome needs a
            # rotation-aware box; both are placed absolutely.
            return _solve_absolute(layout, skin, path)
        cur = _measure_current(layout, skin, path)
        if cur is None:
            return (edits or None), "measurement is rect-anchored or implausible"
        ours, measured = cur
        if any(m.get("source") == "ringfit" for m in measured):
            # The image-aligned ring is the better geometry for a fused
            # grid; place absolutely and let the fixed point check it.
            return _solve_absolute(layout, skin, path)
        if not _consistent(ours, measured, w, h):
            return (edits or None), "measured box is not the slot"
        rough = _worst_y(ours, measured)
        x_clean = max(
            max(abs(m["bbox"][0] - o.get("aabb", o["rect"])[0]),
                abs(m["bbox"][2] - o.get("aabb", o["rect"])[2]))
            for o, m in zip(ours, measured)) <= 5.0
        if rough > 5.0 and x_clean:
            solved, reason = _solve_occluded(layout, skin, path)
            if solved is not None:
                return solved, None
            if _uniform_groups(slots, measured) is not None:
                # The reference scales the authored group uniformly; the
                # uniform write is exact, and it snaps a clipped ring to
                # its group's median height.
                return _solve_uniform(layout, skin, path)
        old_band = layout.get("bandFit", 0.845)
        band = _fit_band(layout, skin, measured)
        if band is None:
            return (edits or None), "measured group does not fit the band"
        layout["bandFit"] = band
        ours = cb.mapped_slots(layout, skin)
        worst = _worst_y(ours, measured)
        if worst > 0.1 * h:
            layout["bandFit"] = old_band
            return (edits or None), f"y residual {worst:.0f} is not uniform"
        if abs(band - old_band) >= 0.005:
            edits.insert(0, f"bandFit {old_band:.3f}->{band:.3f}")
    return edits or None, None


def fit_slots(doc, skin, refs, modes, dry, category=None):
    """Fit and report; writes the document only when `dry` is false."""
    changed = False
    print(f"\nfit {'+'.join(sorted(modes))}"
          f"{' (dry run, nothing written)' if dry else ''}:")
    for layout in doc["templates"]:
        if category and layout.get("category") != category:
            continue
        path = refs.get(layout["id"])
        if not path:
            continue
        edits, reason = fit_layout(layout, skin, path, modes)
        if edits:
            changed = True
            print(f"  {layout['id']:22s} " + "; ".join(edits))
        elif reason:
            print(f"  skip {layout['id']:22s} {reason}")
    if changed and not dry:
        text = json.dumps(doc, indent=2, ensure_ascii=False) + "\n"
        with open(os.path.join(ROOT, "assets/templates/templates.json"),
                  "w") as f:
            f.write(text)
        print("wrote assets/templates/templates.json")
    return changed


def main(argv):
    ap = argparse.ArgumentParser()
    ap.add_argument("--category")
    ap.add_argument("--csv")
    ap.add_argument("--fit-y", action="store_true",
                    help="fit bandFit (vertical fill) from the captures")
    ap.add_argument("--fit-x", action="store_true",
                    help="fit only x/width (the mapping is the identity in x)")
    ap.add_argument("--fit-dry", action="store_true",
                    help="report the proposed rect changes, write nothing")
    ap.add_argument("--rewrite", action="store_true",
                    help="fit templates.json slot rects to the measured refs")
    a = ap.parse_args(argv)
    if a.rewrite:
        a.fit_x = a.fit_y = True
    if a.fit_dry and not (a.fit_x or a.fit_y):
        ap.error("--fit-dry needs --fit-x, --fit-y or --rewrite")
    doc = load_json("assets/templates/templates.json")
    templates = doc["templates"]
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
        try:
            measured = measure_ref(path, layout, ours)
        except SystemExit:
            continue
        for i, (mine, ref) in enumerate(zip(ours, measured)):
            rect = mine.get("aabb", mine["rect"])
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
            d = [round(r - m, 1) for r, m in zip(ref["bbox"], rect)]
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
    modes = {m for m, on in (("x", a.fit_x), ("y", a.fit_y)) if on}
    if modes:
        fit_slots(doc, skin, refs, modes, dry=a.fit_dry,
                  category=a.category)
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
