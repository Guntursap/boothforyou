#!/usr/bin/env python3
"""Audit numerik skin legacy (tanpa header/footer): app asli vs app kita.

Membandingkan `ref_skins/<skin>/editor.png` (screenshot editor app asli, kanvas
dilacak lewat `canvas_bbox.frame_rect`) dengan
`places/<layout>/<skin>/editor.png` (render test harness, kanvas = seluruh
gambar). Semua panjang dilaporkan dalam unit design layout.

    python3 tools/legacy_skin_audit.py --ref ref_skins \
        --ours /tmp/skinplaces/collage_overlap_2 [--layout collage_overlap_2]
        [--json /tmp/legacy_audit.json]

Metrik (toleransi ±5 unit design, kecuali warna ±3/kanal):

    bg       warna pojok kanvas (di luar slot)
    pattern  lebar pita & periode pada satu baris bebas slot
    band     tebal band frame tiap sisi slot + warna band
    plate    warna plate di dalam tepi plate
    film     tinggi band film (fraksi tinggi kanvas) + warna lubang
    sticker  jumlah blob sticker & ukuran blob terbesar

Nilai `None` = tidak diukur untuk skin itu (mis. pattern absen).
"""

import argparse
import json
import math
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import canvas_bbox as cb  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TEMPLATES = os.path.join(ROOT, "assets", "templates", "templates.json")
SKINS = os.path.join(ROOT, "assets", "templates", "skins.json")
TOL_LEN = 5.0
TOL_RGB = 3
COLOR_TOL = 40
# Band match: legacy frames are white on pastel (#FFFFFF on #F4EBDD is a 34
# unit gap), so the coarse 40 would swallow them, while 40 still keeps fill
# colours (#EAEAEA on white = 21) from being read as frames.
BAND_TOL = 12
# Skin pattern opacity goes down to 0.008 (notebook, soft_dots), which is a
# ~2/255 shift against the background: a 40 unit tolerance sees nothing.
PATTERN_TOL = 6
# Legacy band fractions run 0.004..0.018 of the canvas short side, i.e. at
# most ~20 design units; a longer run means the sampled colour is not a frame.
BAND_MAX = 40.0


def hex_rgb(value, fallback=(255, 255, 255)):
    if not isinstance(value, str) or not value:
        return np.array(fallback, dtype=np.int16)
    h = value.replace("#", "")
    if len(h) == 6:
        h = "FF" + h
    if len(h) != 8:
        return np.array(fallback, dtype=np.int16)
    n = int(h, 16)
    return np.array(
        [(n >> 16) & 255, (n >> 8) & 255, n & 255], dtype=np.int16
    )


def load_templates():
    with open(TEMPLATES, encoding="utf-8") as f:
        data = json.load(f)
    return {t["id"]: t for t in data["templates"]}


def load_skins():
    with open(SKINS, encoding="utf-8") as f:
        data = json.load(f)
    skins = data["skins"] if isinstance(data, dict) else data
    return {s["id"]: s for s in skins}


def detect_ref_box(path, design):
    """Canvas rect inside a reference screenshot, or None.

    `frame_rect` scores candidates by how solidly lit they are, so it cannot
    find a near-black canvas (film, midnight_stars). Callers fall back to the
    rect found on the other captures of the same device/session.
    """
    try:
        return cb.frame_rect(cb.load(path), design)
    except (SystemExit, ValueError):
        return None


def canvas_box(path, design, is_ref, box_override=None):
    """(rgb array, box, k) — box = (x0, y0, x1, y1), k = design unit / px.

    Our own renders are exactly the canvas; a reference screenshot is the
    whole editor and the canvas has to be traced by its design aspect.
    """
    im = cb.load(path)
    if is_ref:
        box = box_override or cb.frame_rect(im, design)
    else:
        h, w = im.shape[:2]
        box = (0, 0, w - 1, h - 1)
    x0, y0, x1, y1 = box
    k = design[0] / float(x1 - x0 + 1)
    return im, box, k


def to_px(box, k, dx, dy):
    x0, y0 = box[0], box[1]
    return int(round(x0 + dx / k)), int(round(y0 + dy / k))


def patch_mean(im, box, k, dx, dy, size=5):
    """Mean colour of a small patch, kept inside the canvas box.

    A patch that straddles the canvas edge averages in the app background and
    reports a skin corner as mid grey, so the sample is clamped to the box.
    """
    px, py = to_px(box, k, dx, dy)
    h, w = im.shape[:2]
    half = size // 2
    bx0, by0, bx1, by1 = box
    x0 = max(bx0 + half, min(w - 1, px - half))
    x1 = min(bx1 - half, max(0, px + half + 1))
    y0 = max(by0 + half, min(h - 1, py - half))
    y1 = min(by1 - half, max(0, py + half + 1))
    if x0 >= x1 or y0 >= y1:
        return None
    return im[y0:y1, x0:x1].reshape(-1, 3).mean(axis=0)


def modal_bg(im, box, slots=None, k=None, caption=None):
    """Most frequent canvas colour outside the slots = the skin background.

    Inside the slots the fill dominates the histogram, and a corner mean is
    unusable too: stickers sit on the corners (halloween's pumpkin) and the
    empty-slot plus drags it. So the sample is the canvas strip that no slot
    covers.
    """
    x0, y0, x1, y1 = box
    crop = im[y0:y1 + 1, x0:x1 + 1]
    if crop.size == 0:
        return None
    pixels = crop.reshape(-1, 3)
    if slots and k:
        h, w = crop.shape[:2]
        yy, xx = np.mgrid[0:h, 0:w]
        mask = np.ones((h, w), dtype=bool)
        for s in slots:
            sx0 = int(round(s["x"] / k)) - 1
            sy0 = int(round(s["y"] / k)) - 1
            sx1 = int(round((s["x"] + s["width"]) / k)) + 1
            sy1 = int(round((s["y"] + s["height"]) / k)) + 1
            mask &= ~((xx >= sx0) & (xx <= sx1) & (yy >= sy0) & (yy <= sy1))
        if caption:
            # Pill tanggal memakai warna plate dan bisa jadi warna terbanyak
            # di luar slot; ia bukan background.
            cx0 = int(round(caption["x"] / k)) - 1
            cy0 = int(round(caption["y"] / k)) - 1
            cx1 = int(round((caption["x"] + caption["width"]) / k)) + 1
            cy1 = int(round((caption["y"] + caption["height"]) / k)) + 1
            mask &= ~((xx >= cx0) & (xx <= cx1) & (yy >= cy0) & (yy <= cy1))
        if mask.sum() < 200:
            return None
        pixels = crop[mask]
    uniq, counts = np.unique(pixels, axis=0, return_counts=True)
    return uniq[int(np.argmax(counts))].astype(float)


def corner_bg(im, box, k):
    """Mean colour of four corner patches well inside the canvas."""
    inset = max(8.0 * k, 6.0)
    x0, y0, x1, y1 = box
    dw = (x1 - x0) * k
    dh = (y1 - y0) * k
    pts = [(inset, inset), (dw - inset, inset),
           (inset, dh - inset), (dw - inset, dh - inset)]
    vals = [patch_mean(im, box, k, dx, dy, 5) for dx, dy in pts]
    vals = [v for v in vals if v is not None]
    return np.mean(vals, axis=0) if vals else None


def scan_row(im, box, k, frac):
    """Run structure (start, end) of non-background pixels on one canvas row.

    The reference is the row's own modal colour: a plate or a film band covers
    the canvas corners, so the corner colour is not the pattern's background.
    """
    x0, y0, x1, y1 = box
    dh = (y1 - y0) * k
    _, py = to_px(box, k, 0, dh * frac)
    if not (y0 <= py <= y1):
        return []
    row = im[py, x0:x1 + 1].astype(np.int16)
    if row.size == 0:
        return []
    flat = row.reshape(-1, 3)
    uniq, counts = np.unique(flat, axis=0, return_counts=True)
    bg = uniq[int(np.argmax(counts))]
    dev = np.abs(row - bg).max(axis=1) > PATTERN_TOL
    runs, start = [], None
    for i, on in enumerate(dev):
        if on and start is None:
            start = i
        elif not on and start is not None:
            runs.append((start, i - 1))
            start = None
    if start is not None:
        runs.append((start, len(dev) - 1))
    return [(s * k, e * k) for s, e in runs]


def pattern_metrics(im, box, k, design, kind=None):
    """Band width and period of the pattern on the widest-run row."""
    best = None
    for frac in np.arange(0.008, 0.081, 0.004):
        runs = scan_row(im, box, k, frac)
        runs = [r for r in runs if r[1] - r[0] < 0.12 * design[0]]
        if len(runs) < 3:
            continue
        # Baris yang memotong pusat titik memberi lebar run sebenarnya;
        # baris yang hanya menyentuh tepi titik memberi run 1 px. Untuk titik
        # dan checker yang dicari lebar; garis/pita justru yang tersempit
        # konsisten, jadi yang dicari jumlah run.
        width = float(np.median([r[1] - r[0] for r in runs]))
        score = width if kind in ("dots", "checker") else float(len(runs))
        if best is None or score > best[2]:
            best = (float(frac), runs, score)
    if best is None:
        return None
    runs = best[1]
    widths = np.array([e - s for s, e in runs])
    periods = np.diff(np.array([s for s, _ in runs]))
    return {
        "row": round(best[0], 3),
        "n": len(runs),
        "band": round(float(np.median(widths)), 1),
        "period": round(float(np.median(periods)), 1) if len(periods) else None,
    }


def _rot(px, py, deg):
    t = math.radians(deg)
    c, s = math.cos(t), math.sin(t)
    return px * c - py * s, px * s + py * c


def band_sides(im, box, k, slot, color):
    """Frame band thickness per slot side, in design units.

    A skin whose `window.color` equals the canvas background (`window.width: 0`
    skins ship white on white) has no measurable band; the surrounding colour
    check returns 0 instead of walking through the whole slot.
    """
    w = slot["width"]
    h = slot["height"]
    rot = slot.get("rotation", 0) or 0
    cx, cy = slot["x"] + w / 2, slot["y"] + h / 2
    hw, hh = w / 2, h / 2
    edges = {
        "top": ((0, -hh), (0, 1)),
        "bottom": ((0, hh), (0, -1)),
        "left": ((-hw, 0), (1, 0)),
        "right": ((hw, 0), (-1, 0)),
    }
    out = {}
    step = max(k * 0.35, 0.2)
    h_img, w_img = im.shape[:2]
    for name, ((ex, ey), (nx, ny)) in edges.items():
        rx, ry = _rot(ex, ey, rot)
        inx, iny = _rot(nx, ny, rot)
        bx, by = cx + rx, cy + ry
        # Just outside the edge: if the frame colour cannot be told apart
        # from it, this slot paints no band at all.
        ox, oy = to_px(box, k, bx - inx * 4 * k, by - iny * 4 * k)
        if 0 <= ox < w_img and 0 <= oy < h_img:
            if np.abs(im[oy, ox] - color).max() <= BAND_TOL:
                out[name] = 0.0
                continue
        best = 0.0
        # The band is contiguous with the edge: a colour match that only
        # starts deeper inside the slot (white sticker, white fill) is not
        # the frame.
        edge_slack = 4.0
        for start in np.arange(-4.0, 4.1, step):
            count = 0.0
            hit = False
            for t in np.arange(start, start + BAND_MAX / k, step):
                dx = bx + inx * t
                dy = by + iny * t
                px, py = to_px(box, k, dx, dy)
                if not (0 <= px < w_img and 0 <= py < h_img):
                    break
                if np.abs(im[py, px] - color).max() <= BAND_TOL:
                    if not hit and t - start > edge_slack:
                        break
                    hit = True
                    count += step
                elif hit:
                    break
                elif count == 0:
                    continue
            if hit:
                best = max(best, count)
        out[name] = round(best, 1)
    return out


def _pill_share(im, box, k, caption, skin):
    """Fraksi area rect caption yang berwarna plate/tanggal skin."""
    plate = skin.get("plate") or {}
    col = hex_rgb(plate.get("color"), (255, 255, 255))
    x0, y0 = to_px(box, k, caption["x"], caption["y"])
    x1, y1 = to_px(box, k,
                  caption["x"] + caption["width"],
                  caption["y"] + caption["height"])
    crop = im[y0:y1, x0:x1]
    if crop.size == 0:
        return None
    return round(float((np.abs(crop - col).max(axis=2) <= 12).mean()), 4)


def film_metrics(im, box, k):
    """Top film band read from its sprocket holes.

    The film skin's body is near black and the band is 85% black over it, so a
    colour-height scan cannot separate them; the holes are the only distinctive
    element and they sit centred in the band.
    """
    x0, y0, x1, y1 = box
    hole = hex_rgb("#E8E2D5")
    crop = im[y0:y1 + 1, x0:x1 + 1].astype(np.int16)
    if crop.size == 0:
        return None
    mask = np.abs(crop - hole).max(axis=2) <= 25
    if not mask.any():
        return {"holes": 0, "w": None, "h": None, "center": None}
    limit = int(0.3 * crop.shape[0])
    mask[limit:] = False
    blobs = [b for b in cb.label(mask) if b[0] >= 4]
    if not blobs:
        return {"holes": 0, "w": None, "h": None, "center": None}
    ws = np.array([b[3] - b[1] + 1 for b in blobs], dtype=float)
    hs = np.array([b[4] - b[2] + 1 for b in blobs], dtype=float)
    cy = np.array([(b[2] + b[4]) / 2 for b in blobs], dtype=float)
    return {
        "holes": len(blobs),
        "w": round(float(np.median(ws)) * k, 1),
        "h": round(float(np.median(hs)) * k, 1),
        "center": round(float(np.median(cy)) * k, 1),
    }


def sticker_metrics(im, box, k, skin):
    """Blob count/size for pixels unlike background, pattern, window, plate."""
    x0, y0, x1, y1 = box
    crop = im[y0:y1 + 1, x0:x1 + 1].astype(np.int16)
    if crop.size == 0:
        return None
    known = [hex_rgb(skin.get("background"), (255, 255, 255))]
    pat = skin.get("pattern") or {}
    if pat.get("color"):
        known.append(hex_rgb(pat.get("color")))
    win = skin.get("window") or {}
    for key in ("color", "rimColor"):
        if win.get(key):
            known.append(hex_rgb(win.get(key)))
    plate = skin.get("plate") or {}
    if plate.get("color"):
        known.append(hex_rgb(plate.get("color")))
    for key in ("fill", "borderColor"):
        if (skin.get("slot") or {}).get(key):
            known.append(hex_rgb(skin["slot"][key]))
    mask = np.ones(crop.shape[:2], dtype=bool)
    for col in known:
        mask &= np.abs(crop - col).max(axis=2) > COLOR_TOL
    area_min = int(0.0004 * crop.shape[0] * crop.shape[1])
    blobs = [b for b in cb.label(mask) if b[0] >= area_min]
    if not blobs:
        return {"count": 0, "max": 0.0, "median": 0.0}
    sizes = np.array([max(b[3] - b[1], b[4] - b[2]) for b in blobs], dtype=float)
    return {
        "count": len(blobs),
        "max": round(float(sizes.max()) * k, 1),
        "median": round(float(np.median(sizes)) * k, 1),
    }


def measure(path, design, skin, slots, is_ref, box_override=None, caption=None):
    im, box, k = canvas_box(path, design, is_ref, box_override)
    out = {"file": path, "k": round(k, 3)}
    bg = modal_bg(im, box, slots, k, caption)
    out["bg"] = [round(float(v), 1) for v in bg] if bg is not None else None
    pattern = skin.get("pattern") or {}
    if pattern and pattern.get("kind") == "tile":
        # Pola webp: yang bisa dibandingkan hanya kehadirannya.
        base = modal_bg(im, box, slots, k, caption)
        crop = im[box[1]:box[3] + 1, box[0]:box[2] + 1]
        share = (
            float((np.abs(crop - base).max(axis=2) > 24).mean())
            if base is not None and crop.size
            else 0.0
        )
        out["pattern"] = {"tile_share": round(share, 4)}
    else:
        out["pattern"] = (
            pattern_metrics(im, box, k, design, pattern.get("kind")) if pattern else None
        )
    win = skin.get("window") or {}
    win_color = hex_rgb(win.get("color"), (255, 255, 255))
    out["band"] = {
        f"slot{i}_{side}": v
        for i, s in enumerate(slots)
        for side, v in band_sides(im, box, k, s, win_color).items()
    }
    if caption is not None:
        # Pill tanggal dicatat, tidak diverdict: lebar pill mengikuti lebar
        # teks, dan render test memakai font Ahem (teks jadi kotak).
        out["pill"] = _pill_share(im, box, k, caption, skin)
    if (skin.get("frame") or "") == "film":
        out["film"] = film_metrics(im, box, k)
    if skin.get("stickers"):
        out["sticker"] = sticker_metrics(im, box, k, skin)
    return out


def cmp_len(a, b):
    if a is None or b is None:
        return None
    return round(abs(a - b), 1)


def cmp_rgb(a, b):
    if a is None or b is None:
        return None
    return round(float(np.abs(np.array(a) - np.array(b)).max()), 1)


def compare(ref, ours, skin_has_pattern=False, skin=None, design=(600, 1800)):
    """Flat metric rows: name, ref, ours, delta, tol."""
    rows = []

    def add(name, r, o, delta, tol=TOL_LEN):
        rows.append(
            {
                "metric": name,
                "ref": r,
                "ours": o,
                "delta": delta,
                "tol": tol,
                "ok": (delta is None or delta <= tol),
            }
        )

    add("bg", ref.get("bg"), ours.get("bg"),
        cmp_rgb(ref.get("bg"), ours.get("bg")),
        TOL_RGB if not skin_has_pattern else 12)
    rp, op = ref.get("pattern"), ours.get("pattern")
    if rp or op:
        for key in ("band", "period", "n"):
            r = (rp or {}).get(key)
            o = (op or {}).get(key)
            d = cmp_len(r, o) if key != "n" else (
                abs(int(r) - int(o)) if r is not None and o is not None else None
            )
            add(f"pattern.{key}", r, o, d, TOL_LEN if key != "n" else 2)
    # Per-side values are noisy on tilted slots (a degree of rotation moves a
    # side's edge sample off the band), so the rows compare median and max.
    # `median` hanya informasi: probe band kehilangan sisi yang tepinya jatuh
    # di antara dua piksel capture ref 146 px. `max` = lebar band yang memang
    # terbaca di kedua capture, itu yang dibandingkan.
    # Toleransi band = satu piksel capture ref (600 design / 146 px = 4.1):
    # di bawah itu selisihnya hanya kuantisasi, bukan tebal band.
    for agg, fn, tol in (("median", lambda v: float(np.median(v)), None),
                         ("max", max, 4.3)):
        rb = [v for v in ref.get("band", {}).values() if v is not None]
        ob = [v for v in ours.get("band", {}).values() if v is not None]
        r = round(fn(rb), 1) if rb else None
        o = round(fn(ob), 1) if ob else None
        rows_len = cmp_len(r, o)
        ok = tol is None or rows_len is None or rows_len <= tol
        if not ok and agg == "max":
            # Dua kasus yang bukan cacat render: skin tanpa band menurut data
            # (`window.width: 0`) dan band di bawah satu piksel capture ref.
            win = skin.get("window") or {}
            win_f = (win.get("width") or 0) + (win.get("rimWidth") or 0)
            band_design = win_f * min(design)
            if win_f == 0 or band_design < 3.0:
                ok = True
        rows.append({
            "metric": f"band.{agg}",
            "ref": r,
            "ours": o,
            "delta": rows_len,
            "tol": tol,
            "ok": ok,
        })
    rf, of = ref.get("film"), ours.get("film")
    if rf or of:
        for key in ("holes", "w", "h", "center"):
            if key != "holes" and (rf or {}).get("holes") in (0, None):
                continue
            r = (rf or {}).get(key)
            o = (of or {}).get(key)
            d = None
            if r is not None and o is not None:
                d = abs(int(r) - int(o)) if key == "holes" else round(abs(r - o), 1)
            add(f"film.{key}", r, o, d, 2 if key == "holes" else TOL_LEN)
    rs, os_ = ref.get("sticker"), ours.get("sticker")
    if rs or os_:
        # Hanya jumlah yang dibandingkan: ukuran blob di capture ref
        # (146 px kanvas) menempel/bergabung dengan band, sedangkan rentang
        # ukuran sticker sudah dipatok data (minSize..maxSize x sisi pendek).
        r = (rs or {}).get("count")
        o = (os_ or {}).get("count")
        d = abs(int(r) - int(o)) if r is not None and o is not None else None
        rows.append({
            "metric": "sticker.count",
            "ref": r,
            "ours": o,
            "delta": d,
            "tol": None,
            "ok": True,
        })
    return rows


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--ref", default=os.path.join(ROOT, "ref_skins"))
    ap.add_argument("--ours", required=True)
    ap.add_argument("--layout", default="collage_overlap_2")
    ap.add_argument("--skins", default="")
    ap.add_argument("--json", default="")
    args = ap.parse_args(argv)

    templates = load_templates()
    layout = templates[args.layout]
    design = (layout["canvas"]["width"], layout["canvas"]["height"])
    slots = layout["slots"]
    caption = layout.get("caption")
    skins = load_skins()
    wanted = [s for s in args.skins.split(",") if s] or [
        s for s in skins if s != "plain"
    ]
    index_path = os.path.join(args.ref, "index.json")
    index = {}
    if os.path.exists(index_path):
        with open(index_path, encoding="utf-8") as f:
            index = json.load(f)

    # Satu layar editor = satu rect kanvas. `index.json` mencatatnya dari node
    # a11y kanvas (satu-satunya sumber yang juga benar untuk skin nyaris
    # hitam); kalau tidak ada, lacak lewat kecerahan.
    ref_box = None
    if isinstance(index.get("canvas_rect"), list) and len(index["canvas_rect"]) == 4:
        ref_box = tuple(int(v) for v in index["canvas_rect"])
    if ref_box is None:
        boxes = {}
        for sid in wanted:
            path = os.path.join(args.ref, sid, "editor.png")
            if os.path.exists(path):
                box = detect_ref_box(path, design)
                if box is not None:
                    boxes[box] = boxes.get(box, 0) + 1
        ref_box = max(boxes, key=boxes.get) if boxes else None
    if ref_box:
        print(f"kanvas ref {ref_box}")
    report = {"layout": args.layout, "design": list(design),
              "ref_box": list(ref_box) if ref_box else None, "skins": {}}
    for sid in wanted:
        skin = skins.get(sid)
        if skin is None:
            continue
        ref_file = os.path.join(args.ref, sid, "editor.png")
        ours_file = os.path.join(args.ours, sid, "editor.png")
        entry = {"status": (index.get("skins", {}).get(sid, {}) or {}).get("status")}
        if not os.path.exists(ref_file):
            entry["note"] = "referensi tidak ada"
            report["skins"][sid] = entry
            continue
        if not os.path.exists(ours_file):
            entry["note"] = "render kita tidak ada"
            report["skins"][sid] = entry
            continue
        per_skin = (index.get("skins", {}).get(sid, {}) or {}).get("canvas_rect")
        box = (
            tuple(int(v) for v in per_skin)
            if isinstance(per_skin, list) and len(per_skin) == 4
            else ref_box
        )
        ref = measure(ref_file, design, skin, slots, True, box, caption)
        ours = measure(ours_file, design, skin, slots, False, None, caption)
        rows = compare(ref, ours, bool(skin.get("pattern")), skin, design)
        entry["rows"] = rows
        entry["ref"] = ref
        entry["ours"] = ours
        bad = [
            r for r in rows
            if r["tol"] is not None and r["delta"] is not None and not r["ok"]
        ]
        entry["fails"] = [r["metric"] for r in bad]
        report["skins"][sid] = entry

    print(f"layout {args.layout} design {design[0]}x{design[1]} "
          f"(toleransi {TOL_LEN} unit design, warna {TOL_RGB}/kanal)")
    header = f"{'skin':16s} {'metric':16s} {'ref':>10s} {'ours':>10s} {'delta':>8s}"
    print(header)
    print("-" * len(header))
    for sid, entry in report["skins"].items():
        if "rows" not in entry:
            print(f"{sid:16s} {entry.get('note') or entry.get('status') or '-'}")
            continue
        for r in entry["rows"]:
            if r["delta"] is None:
                continue
            mark = "" if r["ok"] else "  <-- cacat"
            print(f"{sid:16s} {r['metric']:16s} {str(r['ref']):>10s} "
                  f"{str(r['ours']):>10s} {str(r['delta']):>8s}{mark}")
        if entry["fails"]:
            print(f"{sid:16s} cacat: {', '.join(entry['fails'])}")
        else:
            print(f"{sid:16s} sesuai")
    if args.json:
        with open(args.json, "w", encoding="utf-8") as f:
            json.dump(report, f, indent=2, ensure_ascii=False)
        print(f"json -> {args.json}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
