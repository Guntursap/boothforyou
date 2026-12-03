#!/usr/bin/env python3
"""Measure the themed skin band around each slot, in design units.

The band is the `window` frame the original app paints inside every themed
slot (our `SlotStyle.frameBand`). The Thanksgiving references paint it cream,
so the default mask is cream (`r>200, g>180, b>150, r>=b`). A skin whose band
is graded (`trick_or_treat` runs `#FF8A1F -> #FFD666 -> #FF8A1F`) has no single
band colour, so `--mask bg` measures the run that differs from the skin's
`background`, and `--mask rim` measures the solid `rimColor` line at the band's
outer edge and derives the whole band from its authored share
(`rimWidth / (window.width + rimWidth)`); the rim is the only part of a graded
band with one unambiguous colour.

Lengths come out in the layout's design units, scaled by `ky` from
`plain_audit._card_bbox`, so a 480 px reference capture and a 1080 px device
capture compare 1:1.

Both formulas use the slot's own short side (the band follows the slot, not
the canvas):

  thick_A = (window.width + window.rimWidth) * slotShort + 1   # no gain
  thick_B = thick_A_terms * 1.25 + 1                           # kSlotBandGain

`thick_A` includes `rimWidth` because `frameWidth` does, and on the rim-less
skins (`happy_thanksgiving`, `merry_christmas`) it is `window.width *
slotShort + 1` exactly.

Usage:
  band_thickness.py --dir preview/strip_themed --skin trick_or_treat --mask rim
  band_thickness.py                                  # measure ref_thanksgiving
  band_thickness.py --dir preview/strip_themed --skin trick_or_treat --mask bg
  band_thickness.py --ref ref_thanksgiving --csv tools/band_thickness_baseline.csv
"""
import argparse
import json
import os
import sys

TOOLS_DIR = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, TOOLS_DIR)

import numpy as np  # noqa: E402
import canvas_bbox as cb  # noqa: E402
import parity_audit as parity  # noqa: E402
import plain_audit as pa  # noqa: E402

ROOT = cb.ROOT
TEMPLATES = os.path.join(ROOT, "assets", "templates", "templates.json")
THEMES = os.path.join(ROOT, "assets", "templates", "skins", "themes.json")
BAND_GAIN = 1.25  # slot_style.kSlotBandGain, the gain under test
CREAM = np.array([255, 241, 220], dtype=np.int16)  # canvas_bbox cream
CREAM_TOL = 140  # channel distance at which a pixel stops being cream
BG_TOL = 60  # channel distance at which a pixel is fully not background
RIM = np.array([255, 255, 255], dtype=np.int16)  # `window.rimColor` default
RIM_TOL = 60  # channel distance at which a pixel stops being the rim
RUN_MIN = 0.6  # row weight that still belongs to the band

_TEMPLATES = {}


def load_templates():
    if not _TEMPLATES:
        with open(TEMPLATES, encoding="utf-8") as f:
            for t in json.load(f)["templates"]:
                _TEMPLATES[t["id"]] = t
    return _TEMPLATES


def load_skins():
    with open(THEMES, encoding="utf-8") as f:
        return {s["id"]: s for s in json.load(f)["skins"]}


def parse_hex(text, default=None):
    if not isinstance(text, str) or not text.startswith("#"):
        return default
    try:
        v = int(text[1:].ljust(6, "0")[:6], 16)
    except ValueError:
        return default
    return np.array([(v >> 16) & 255, (v >> 8) & 255, v & 255], dtype=np.int16)


def themed_slots(layout):
    """`themeSlots` when it lines up with `slots`, else None."""
    slots = layout.get("slots") or []
    themed = layout.get("themeSlots") or []
    if themed and len(themed) == len(slots):
        return themed
    return None


def band_terms(skin):
    """(window.width, window.rimWidth) of a themed skin."""
    win = skin.get("window") or {}
    return float(win.get("width") or 0), float(win.get("rimWidth") or 0)


def formula(slot, win_w, rim_w, gain):
    short = min(slot["width"], slot["height"])
    return (win_w + rim_w) * short * gain + 1.0


def _band_mask(im, mask, skin):
    """Fractional band weight per pixel (1 = band, 0 = background).

    A hard `r>200, g>180, b>150, r>=b` mask quantises every reading to whole
    pixels, and on a 480 px capture one pixel is 2.6 design units — coarser
    than the difference the gain tests are looking for. The weights keep the
    antialiased first/last row of the band, so the run sum lands between two
    whole pixels.
    """
    if mask == "band":
        # Handled by `_body_weight`: the body colour is per capture.
        raise ValueError("band mask needs the slot rect")
    if mask == "rim":
        col = parse_hex(skin.get("window", {}).get("rimColor"), RIM)
        return np.clip(1 - np.abs(im - col).max(axis=2) / RIM_TOL, 0, 1)
    if mask == "cream":
        return np.clip(1 - np.abs(im - CREAM).max(axis=2) / CREAM_TOL, 0, 1)
    bg = parse_hex(skin.get("background"), np.array([0, 0, 0], dtype=np.int16))
    return np.clip(np.abs(im - bg).max(axis=2) / float(BG_TOL), 0, 1)


def _body_colour(im, x0, y0, w, h):
    """Modal colour of the canvas body inside an empty themed slot.

    Empty themed slots paint nothing (transparent fill), so their interior is
    the skin's canvas body; sampling 20-35% in avoids the centred plus mark
    and the decorations that sit on the frame.
    """
    patch = im[int(y0 + h * 0.20):int(y0 + h * 0.35),
               int(x0 + w * 0.20):int(x0 + w * 0.35)]
    if patch.size == 0:
        return None
    flat = patch.reshape(-1, 3)
    values, counts = np.unique(flat, axis=0, return_counts=True)
    return values[int(np.argmax(counts))]


def _body_weight(im, body):
    """Band weight: 1 where the pixel is not the canvas body."""
    return np.clip(np.abs(im - body).max(axis=2) / 40.0, 0, 1)


FRAME = "card"  # `card` = plain_audit._card_bbox, `canvas` = canvas_bbox


def _card_scale(png, layout):
    cw = float(layout["canvas"]["width"])
    ch = float(layout["canvas"]["height"])
    if FRAME == "canvas":
        # Our own preview captures: the app draws only the canvas on a black
        # screen, and `plain_audit._card_bbox` drops the first 60 rows, which
        # clips a canvas that starts higher (measured: `strip_classic_3` at
        # 1080x2400 starts below row 60, so every y was shifted by ~7 px).
        bbox = cb.frame_rect(cb.load(png), (cw, ch))
    else:
        bbox = pa._card_bbox(png)
    if bbox is None:
        return None
    bx0, by0, bx1, by1 = bbox
    return bx0, by0, (bx1 - bx0 + 1) / cw, (by1 - by0 + 1) / ch


def _edge_run(profile, start, step, limit):
    """Thickness of the first band run of one edge, in pixels.

    `profile` is the band weight sampled outward-in; `start` is the first
    index inside the slot rect, `step` +1 (top/left) or -1 (bottom/right).
    The run is the contiguous rows above [RUN_MIN] from that side. A run
    longer than `limit` means a photo or a decoration kept the edge bright,
    not the frame, so the sample is dropped.
    """
    total = 0.0
    i = start
    seen = False
    first = None
    while 0 <= i < profile.size:
        w = profile[i]
        if w > RUN_MIN:
            total += w
            if first is None:
                first = i
            seen = True
        elif seen:
            break
        i += step
        if total > limit:
            return None
    if not seen or total <= 0:
        return None
    # Both cut rows still hold part of the band's coverage: the one just
    # outside the run (the outer edge's antialiasing) and the one that failed
    # inside it.
    for j in (i, first - step):
        if 0 <= j < profile.size:
            total += profile[j]
    return total


def _edge_extent(profile, start, step, limit):
    """Outer-to-inner extent of the band on one edge, in pixels.

    Used by the `band` mask, where the middle rings of a graded band come
    close to the body colour: the band is the span from its outermost to its
    innermost pixel above [RUN_MIN], and eight sub-threshold pixels in a row
    end it (that is the slot interior, not the band — measured: the low-weight
    stretch inside a graded band is band/4, i.e. 4-5 px at 1080 px).
    """
    first = last = None
    gap = 0
    i = start
    while 0 <= i < profile.size:
        if profile[i] > RUN_MIN:
            if first is None:
                first = i
            last = i
            gap = 0
        elif first is not None:
            gap += 1
            if gap >= 8:
                break
        i += step
        if first is not None and abs(i - first) > 4 * limit:
            return None
    if first is None or last is None:
        return None
    px = abs(last - first) + 1
    if px > limit:
        return None
    return px


def measure(png, layout_id, slot_index, skin="happy_thanksgiving",
            mask="cream", scale=None):
    """Band thickness around one slot, in design units (None if unread).

    A single top-edge scan is not reliable: decorations sit on the frame and
    photos run bright up to the band (measured on
    `ref_skin_geometry/decor_zorder/editor_merry_christmas.png`, slots 1-2
    read 150 design and 81 design from the top edge alone). Each of the four
    edges is sampled at 25/50/75% and the median of the readable samples
    wins.

    `scale` overrides the `(bx0, by0, kx, ky)` read from `_card_bbox`.
    """
    layout = load_templates()[layout_id]
    slot = themed_slots(layout)[slot_index]
    card = scale or _card_scale(png, layout)
    if card is None:
        return None
    bx0, by0, kx, ky = card
    skins = load_skins()
    im = cb.load(png)
    win_w, rim_w = band_terms(skins[skin])
    # 1.5x the widest candidate band: a span longer than that is a decoration
    # or a bright photo, never the frame.
    limit = 1.5 * formula(slot, win_w, rim_w, BAND_GAIN)
    x0 = bx0 + slot["x"] * kx
    y0 = by0 + slot["y"] * ky
    wpx = slot["width"] * kx
    hpx = slot["height"] * ky
    if mask == "band":
        body = _body_colour(im, x0, y0, wpx, hpx)
        if body is None:
            return None
        band = _body_weight(im, body)
    else:
        band = _band_mask(im, mask, skins[skin])
    hgt, wid = band.shape
    found = []
    for frac in (0.25, 0.5, 0.75):
        samples = (
            (x0 + frac * wpx, y0, 1, ky, True),           # top
            (x0 + frac * wpx, y0 + hpx, -1, ky, True),    # bottom
            (x0, y0 + frac * hpx, 1, kx, False),          # left
            (x0 + wpx, y0 + frac * hpx, -1, kx, False),   # right
        )
        for px, py, step, axis, vertical in samples:
            # Start 3 px outside the slot rect: the band sits inside it, and
            # the outer antialiased row is part of the band.
            if vertical:
                c = int(round(px))
                if not 0 <= c < wid:
                    continue
                p0 = int(round(py)) + (-3 if step > 0 else 2)
                lo, hi = max(0, p0 - 25), min(hgt, p0 + 25)
                if hi - lo < 3:
                    continue
                prof = band[lo:hi, max(0, c - 2):c + 3].mean(axis=1)
            else:
                r = int(round(py))
                if not 0 <= r < hgt:
                    continue
                p0 = int(round(px)) + (-3 if step > 0 else 2)
                lo, hi = max(0, p0 - 25), min(wid, p0 + 25)
                if hi - lo < 3:
                    continue
                prof = band[max(0, r - 2):r + 3, lo:hi].mean(axis=0)
            start = p0 - lo
            if mask == "band":
                run = _edge_extent(prof, start, step, limit / axis)
            else:
                run = _edge_run(prof, start, step, limit / axis)
            if run is not None:
                found.append(run / axis)
    if not found:
        return None
    thick = float(np.median(found))
    if mask == "rim":
        # Only the rim was measured; scale it back to the whole band.
        thick /= rim_w / (win_w + rim_w)
    return thick


def _ref_pngs(ref_dir):
    """layout id -> reference png, using parity_audit's capture aliases."""
    names = {f[:-4] for f in os.listdir(ref_dir) if f.endswith(".png")}
    out = {}
    for name in sorted(names):
        layout_id = parity.REF_ALIAS.get(name)
        if layout_id is None:
            continue
        out.setdefault(layout_id, os.path.join(ref_dir, name + ".png"))
    return out


def _rows(pngs, skin, mask, layouts=None):
    win_w, rim_w = band_terms(load_skins()[skin])
    for layout_id, png in sorted(pngs.items()):
        if layouts and layout_id not in layouts:
            continue
        layout = load_templates().get(layout_id)
        if layout is None:
            continue
        slots = themed_slots(layout)
        if slots is None:
            continue
        card = _card_scale(png, layout)
        if card is None:
            continue
        for i, slot in enumerate(slots):
            thick = measure(png, layout_id, i, skin=skin, mask=mask,
                            scale=card)
            if thick is None:
                continue
            short = min(slot["width"], slot["height"])
            yield (layout_id, i, thick, short,
                   formula(slot, win_w, rim_w, 1.0),
                   formula(slot, win_w, rim_w, BAND_GAIN))


def _median(values):
    return float(np.median(values)) if values else None


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--ref", default=os.path.join(ROOT, "ref_thanksgiving"),
                    help="directory of reference captures (default: "
                         "ref_thanksgiving, mapped through REF_ALIAS)")
    ap.add_argument("--dir", help="directory of captures named <layout>.png")
    ap.add_argument("--png", help="one capture to measure, with --layout")
    ap.add_argument("--layout", help="layout id of --png")
    ap.add_argument("--skin", default="happy_thanksgiving")
    ap.add_argument("--mask", choices=("cream", "bg", "rim", "band"),
                    default="cream")
    ap.add_argument("--frame", choices=("card", "canvas"),
                    help="card bbox (reference captures, default) or the "
                         "canvas rect (our own preview captures)")
    ap.add_argument("--layouts", help="comma-separated layout whitelist")
    ap.add_argument("--csv", help="write layout,slot,thick_design,"
                                  "slot_short,win_width rows here")
    args = ap.parse_args(argv)

    global FRAME
    if args.frame:
        FRAME = args.frame
    elif args.dir or args.png:
        FRAME = "canvas"
    if args.png:
        if not args.layout:
            ap.error("--png needs --layout")
        pngs = {args.layout: args.png}
    elif args.dir:
        pngs = {f[:-4]: os.path.join(args.dir, f)
                for f in sorted(os.listdir(args.dir)) if f.endswith(".png")}
    else:
        pngs = _ref_pngs(args.ref)
    layouts = ({s.strip() for s in args.layouts.split(",") if s.strip()}
               if args.layouts else None)

    rows = list(_rows(pngs, args.skin, args.mask, layouts))
    if not rows:
        print("no measurable slot; check --ref/--dir, the skin and the mask")
        return 1

    win_w, rim_w = band_terms(load_skins()[args.skin])
    print(f"# skin={args.skin} win_width={win_w} rim_width={rim_w} "
          f"mask={args.mask}")
    if args.mask == "rim":
        print("# derived: band = measured rim * (width + rimWidth) / rimWidth")
    print("layout,slot,thick_design,thick_A,thick_B")
    for layout_id, i, thick, _short, a, b in rows:
        print(f"{layout_id},{i},{thick:.2f},{a:.2f},{b:.2f}")

    err_a = [abs(r[2] - r[4]) for r in rows]
    err_b = [abs(r[2] - r[5]) for r in rows]
    print(f"# n={len(rows)} A: bias={_median([r[2] - r[4] for r in rows]):+.2f} "
          f"median|err|={_median(err_a):.2f}  "
          f"B: bias={_median([r[2] - r[5] for r in rows]):+.2f} "
          f"median|err|={_median(err_b):.2f}")

    if args.csv:
        with open(args.csv, "w", encoding="utf-8") as f:
            f.write("layout,slot,thick_design,slot_short,win_width\n")
            for layout_id, i, thick, short, _a, _b in rows:
                f.write(f"{layout_id},{i},{thick:.2f},{short:.1f},"
                        f"{win_w + rim_w}\n")
        print(f"# wrote {args.csv}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
