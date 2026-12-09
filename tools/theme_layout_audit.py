#!/usr/bin/env python3
"""Audit caption & piksel asing strip band skin tema lintas layout.

Skin tema tidak punya data `stickers`, jadi yang bisa dibandingkan dengan
app asli bukan posisi stiker melainkan dua hal:

  1. `sticker.foreign_<band>`: fraksi piksel di strip header (y 0..slot
     pertama) dan footer (slot terakhir..kanvas) yang berbeda > 40/kanal
     dari warna `background` skin. Strip itu di app asli kosong selain
     artwork band, jadi verdict = "tidak ada objek asing" (ambang 0.30),
     bukan IoU. Strip tak diukur bila `bands` skin tidak punya sisi itu.
  2. `caption.*`: kehadiran pill (`plate.color`), `caption.rel` = posisi
     teks relatif terhadap pusat pill SISI ITU SENDIRI (±0,15 x tinggi
     rect; verdict), `caption.rel_rect` (relatif pusat rect) sebagai
     diagnosis, `cy`/`cx`/`h`/`pill_*`/`color` informasi (render test
     memakai Ahem, warna tanggal ikut setelan proyek).

Rect slot memakai `slots` (bukan `themeSlots`): `innerArea` app asli adalah
slot terluar yang di-deflate `0.15 * sisi terpendek`, jadi clip band harus
dari slot, bukan dari `skin.bands` yang bersatuan design skin.

    python3 tools/theme_layout_audit.py --ref ref_layout_themes \
        --ours /tmp/skinplaces/places [--json /tmp/theme_layout_audit.json]

Semua panjang dalam unit design layout, toleransi angka sama dengan
`legacy_layout_audit.py` (import, bukan salin) supaya ukurannya identik.
"""

import argparse
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import legacy_skin_audit as base  # noqa: E402
import legacy_layout_audit as legacy  # noqa: E402

ROOT = base.ROOT
THEMES = os.path.join(ROOT, "assets", "templates", "skins", "themes.json")
TOL = legacy.TOL
# Artwork band, pola, dan glow memenuhi strip di app asli: fraksi absolut
# terukur 0.016..0.598 pada `ref_layout_themes` (ditulis di CATATAN §12).
# Verdict karena itu selisih searah (render - ref) <= 0.15: yang dicari
# "render menambah objek asing", bukan band yang kosong.
FOREIGN_TOL = 0.15
# Jarak warna pill (plate.color) dan teks (bukan warna terbanyak).
PILL_RGB = 24


def load_themes():
    with open(THEMES, encoding="utf-8") as f:
        data = json.load(f)
    skins = data["skins"] if isinstance(data, dict) else data
    return {s["id"]: s for s in skins}


def resolved_caption(layout, skin):
    """Rect caption yang benar-benar digambar, seperti `caption_geometry.dart`.

    Skin tema membawa `caption` sendiri: (x, y) = pusat pill, y diukur dari
    atas band footer, dan rect-nya dipakai apa adanya; `layout.caption` hanya
    fallback + gerbang. Tanpa ini metrik pill mengukur rect layout dan
    melewatkan sebagian pill.

    `anchor` + `layout_cx/cy` + `skin_cx/cy` (unit design) melaporkan
    perbedaan dua acuan itu: verdict `caption.pill_pos_*` memakai piksel
    ref, sedangkan `caption.anchor` menunjukkan acuan mana yang dipakai
    render. Diukur di `ref_layout_themes`: pill app asli selalu di posisi
    skin (83,0..90,1% tinggi kanvas) walau `layout.caption` di atas/tengah,
    dan `layout.caption` menang hanya pada skin tanpa blok `caption`.
    """
    lc = layout.get("caption")
    cap = skin.get("caption")
    bands = skin.get("bands")
    if not lc or not isinstance(cap, dict) or not isinstance(bands, dict):
        return lc
    design_w = float(bands.get("designWidth") or layout["canvas"]["width"])
    design_h = float(bands.get("designHeight") or layout["canvas"]["height"])
    footer_b = float(bands.get("footer") or 0)
    if design_w <= 0 or design_h <= 0:
        return lc
    try:
        cx = float(cap["x"])
        cy = float(cap["y"])
        w = float(cap["width"])
        h = float(cap["height"])
    except (KeyError, TypeError, ValueError):
        return lc
    canvas_w = float(layout["canvas"]["width"])
    canvas_h = float(layout["canvas"]["height"])
    dxx, dyy = canvas_w / design_w, canvas_h / design_h
    # Skala artwork skin, sama dengan `BandScale.artwork` di Dart.
    art = min(dxx, 1.5 * dyy)
    skin_font = cap.get("fontSize")
    font = (float(lc["fontSize"]) * dyy if skin_font is None
            else float(skin_font) * art)
    height = max(h * art, font * 1.5)
    bottom_gap = (design_h - (cy + design_h - footer_b)) * art
    return {
        "x": cx * dxx - w * art / 2,
        "y": canvas_h - bottom_gap - height / 2,
        "width": w * art,
        "height": height,
        "anchor": "skin",
        "layout_cx": float(lc["x"]) + float(lc["width"]) / 2,
        "layout_cy": float(lc["y"]) + float(lc["height"]) / 2,
        "skin_cx": cx * dxx,
        "skin_cy": canvas_h - bottom_gap - height / 2,
    }


def band_rects(design, layout, skin):
    """Rect strip header/footer dalam unit design; None bila band tak ada."""
    bands = skin.get("bands")
    slots = layout.get("slots") or []
    if not isinstance(bands, dict) or not slots:
        return None, None
    width, height = design
    # Slot tidak selalu terurut: `landscape_hero_3` menaruh slot terbesar
    # di depan (y 29,6 h 542,6) dan `collage_center_5` menutup dengan slot
    # tengah (y 291), jadi `slots[-1]` menghasilkan strip footer yang
    # memotong slot dan metrik "piksel asing" palsu. Pakai tepi sesungguhnya.
    top = min(float(s["y"]) for s in slots)
    bottom = max(float(s["y"] + s["height"]) for s in slots)
    header = (0.0, 0.0, width, top) if bands.get("header") else None
    footer = (0.0, bottom, width, height) if bands.get("footer") else None
    return header, footer


def _clip(rect, k):
    return (int(round(rect[0] / k)), int(round(rect[1] / k)),
            int(round(rect[2] / k)), int(round(rect[3] / k)))


def foreign_share(px, k, rect, color, skip=None):
    """Fraksi piksel strip band yang bukan warna band (dan bukan `skip`)."""
    if rect is None:
        return None
    x0, y0, x1, y1 = _clip(rect, k)
    h, w = px.shape[:2]
    x0, x1 = max(x0, 0), min(x1, w)
    y0, y1 = max(y0, 0), min(y1, h)
    if x1 <= x0 or y1 <= y0:
        return None
    m = np.abs(px[y0:y1, x0:x1] - color).max(axis=2) > base.COLOR_TOL
    if skip is not None:
        sx0, sy0, sx1, sy1 = _clip(skip, k)
        m[max(sy0 - y0, 0):max(sy1 - y0, 0),
          max(sx0 - x0, 0):max(sx1 - x0, 0)] = False
    return round(float(m.mean()), 4)


def _pill_rows(mask, min_span):
    """Baris plate yang membentang selebar pill (run terpanjang).

    Pada `beach_day` pasir putih menyentuh tepi atas rect caption, jadi bbox
    seluruh piksel plate ikut menyeret pusat pill (ref `y0..y1` 0..10 padahal
    pill hanya 4..10). Baris pill selalu membentang >=60% lebar rect; sisa
    plate dari artwork di atasnya hanya beberapa piksel, jadi disaring.
    Glyph Ahem menutupi tengah pill tetapi barisnya tetap membentang penuh,
    jadi tebal isi per baris tidak dipakai sebagai syarat.
    """
    wide = [i for i, row in enumerate(mask) if row.any()
            and (np.nonzero(row)[0].max() - np.nonzero(row)[0].min() + 1)
            >= min_span]
    if not wide:
        return None, None
    runs, start, prev = [], wide[0], wide[0]
    for i in wide[1:]:
        if i == prev + 1:
            prev = i
            continue
        runs.append((start, prev))
        start = prev = i
    runs.append((start, prev))
    return max(runs, key=lambda r: r[1] - r[0] + 1)


def _row_runs(row):
    """Run horizontal `(x0, x1)` inklusif dari satu baris mask."""
    idx = np.nonzero(row)[0]
    if idx.size == 0:
        return []
    breaks = np.nonzero(np.diff(idx) > 1)[0]
    starts = [int(idx[0])] + [int(idx[b + 1]) for b in breaks]
    ends = [int(idx[b]) for b in breaks] + [int(idx[-1])]
    return list(zip(starts, ends))


def _row_runs(row):
    """Run horizontal `(x0, x1)` inklusif dari satu baris mask."""
    idx = np.nonzero(row)[0]
    if idx.size == 0:
        return []
    breaks = np.nonzero(np.diff(idx) > 1)[0]
    starts = [int(idx[0])] + [int(idx[b + 1]) for b in breaks]
    ends = [int(idx[b]) for b in breaks] + [int(idx[-1])]
    return list(zip(starts, ends))


def pill_position(px, k, skin, expected_w, expected_h, pos_hint=None):
    """Bbox pill (pusat + ukuran, unit design) dari SELURUH kanvas.

    Kalau jendela `caption_metrics` ikut rect hitungan sendiri, verdict
    posisi tidak bisa menangkap bug kelas "pill ada di tempat lain": rect
    yang salah memindahkan jendelanya. Deteksi karena itu penuh kanvas, lalu
    penyaringnya per RUN baris (bukan bentang baris): `grid_frame_8` punya
    bingkai slot berwarna plate pada baris yang sama dengan pill, sehingga
    bentang baris melompat 400 px dan pill-nya sendiri hilang. Run yang
    panjangnya dekat lebar pill dikelompokkan per kolom (overlap x, gap
    baris <= 2) lalu dinilai bentuk.

    Kandidat di dalam jendela `pos_hint` (2 lebar x 2 tinggi pill, ditaksir
    dari dua acuan posisi) dipilih lebih dulu; tanpa kandidat di sana
    deteksinya jatuh ke seluruh kanvas. Dengan urutan itu pill yang
    dipindahkan jauh oleh kode tetap tertangkap (jendela kosong -> kandidat
    global), sedangkan artwork kuning yang bentuknya mirip pill tidak
    menang hanya karena ukurannya lebih dekat angka harapan.
    """
    plate = (skin.get("plate") or {}).get("color")
    if not plate:
        return None
    plate_rgb = base.hex_rgb(plate, (255, 255, 255))
    mask = np.abs(px - plate_rgb).max(axis=2) <= PILL_RGB
    if not mask.any():
        return None
    exp_w, exp_h = expected_w / k, expected_h / k
    lo, hi = 0.6 * exp_w, 1.5 * exp_w
    blocks = []  # [x0, x1, last_row, first_row]
    for i, row in enumerate(mask):
        for x0, x1 in _row_runs(row):
            if not (lo <= x1 - x0 + 1 <= hi):
                continue
            for b in blocks:
                if b[2] >= i - 2 and x0 <= b[1] + 2 and x1 >= b[0] - 2:
                    b[0], b[1] = min(b[0], x0), max(b[1], x1)
                    b[2] = i
                    break
            else:
                blocks.append([x0, x1, i, i])
    cands = []
    for x0, x1, last, first in blocks:
        w, h = x1 - x0 + 1, last - first + 1
        if not (1.0 <= h <= 2.2 * exp_h):
            continue
        score = abs(w - exp_w) / exp_w + 0.5 * abs(h - exp_h) / exp_h
        cands.append([score, x0, first, x1, last])
    if not cands:
        return None
    pool = cands
    if pos_hint is not None:
        hx, hy = pos_hint
        near = [c for c in cands
                if abs((c[1] + c[3] + 1) / 2.0 * k - hx) <= expected_w
                and abs((c[2] + c[4] + 1) / 2.0 * k - hy) <= expected_h]
        if near:
            pool = near
    score, bx0, by0, bx1, by1 = min(pool, key=lambda c: c[0])
    return {
        "pos_cx": round((bx0 + bx1 + 1) / 2.0 * k, 1),
        "pos_cy": round((by0 + by1 + 1) / 2.0 * k, 1),
        "pos_w": round((bx1 - bx0 + 1) * k, 1),
        "pos_h": round((by1 - by0 + 1) * k, 1),
        "pos_n_cand": len(cands),
        "pos_score": round(score, 3),
    }


def band_bbox(px, k, rect, color, skip=None, canvas=None):
    """Bbox piksel non-background di strip band (unit design), atau None.

    Satu piksel tepi kanvas dipotong di sisi yang benar-benar menyentuh tepi
    kanvas: capture ref menggambar garis gelap 1 px di tepi kanvas
    (`happy_thanksgiving` baris 0 = (64,18,24) di seluruh lebar), sehingga
    tanpa inset bbox ref selalu 0..lebar penuh dan verdict x hanya mengukur
    artefak capture. Sisi strip yang di tengah kanvas TIDAK dipotong: strip
    tipis (`strip_classic_3` header 31,5 design) isinya cuma puncak glyph,
    dan memotong 1 px di situ membuang seluruh isi ref.
    """
    if rect is None:
        return None
    x0, y0, x1, y1 = _clip(rect, k)
    h, w = px.shape[:2]
    x0, x1 = max(x0, 0), min(x1, w)
    y0, y1 = max(y0, 0), min(y1, h)
    if canvas is not None:
        cw, ch = float(canvas[0]), float(canvas[1])
        if abs(float(rect[0])) < 0.5:
            x0 += 1
        if abs(float(rect[2]) - cw) < 0.5:
            x1 -= 1
        if abs(float(rect[1])) < 0.5:
            y0 += 1
        if abs(float(rect[3]) - ch) < 0.5:
            y1 -= 1
    if x1 <= x0 or y1 <= y0:
        return None
    m = np.abs(px[y0:y1, x0:x1] - color).max(axis=2) > base.COLOR_TOL
    if skip is not None:
        sx0, sy0, sx1, sy1 = _clip(skip, k)
        m[max(sy0 - y0, 0):max(sy1 - y0, 0),
          max(sx0 - x0, 0):max(sx1 - x0, 0)] = False
    ys, xs = np.nonzero(m)
    if ys.size == 0:
        return None
    bx0, bx1 = x0 + int(xs.min()), x0 + int(xs.max())
    by0, by1 = y0 + int(ys.min()), y0 + int(ys.max())
    return {
        "x0": round(bx0 * k, 1),
        "y0": round(by0 * k, 1),
        "x1": round((bx1 + 1) * k, 1),
        "y1": round((by1 + 1) * k, 1),
        "w": round((bx1 - bx0 + 1) * k, 1),
        "h": round((by1 - by0 + 1) * k, 1),
    }


def caption_metrics(px, k, skin, caption, pos=None):
    """Kehadiran pill, pusat/tinggi piksel teks, dan warnanya.

    `pos` = hasil `pill_position` (posisi pill dari seluruh kanvas): dipakai
    verdict `caption.pill_pos_x/y`, bukan `cy`/`pill_cy` yang ikut metrik
    font/window rect.

    Fill-fraction pill tidak sebanding antar sisi: render test memakai Ahem
    (glyph kotak penuh) sehingga pill kita hampir tertutup teks. Karena itu
    verdict pill = kehadiran (bbox pill) dan teks hanya diukur **di dalam
    bbox pill**; di luar pill piksel artwork band akan menggeser `cy`.
    """
    if not caption:
        return None
    x0, y0, x1, y1 = legacy._design_rect(caption, k)
    h, w = px.shape[:2]
    x0, x1 = max(x0, 0), min(x1, w - 1)
    y0, y1 = max(y0, 0), min(y1, h - 1)
    if x1 <= x0 or y1 <= y0:
        return None
    win = px[y0:y1 + 1, x0:x1 + 1]
    plate = (skin.get("plate") or {}).get("color")
    plate_rgb = base.hex_rgb(plate, (255, 255, 255)) if plate else None
    out = {"pill": 0.0, "pill_w": 0.0, "pill_h": 0.0, "present": False}
    if pos:
        out.update(pos)
    if plate_rgb is not None:
        mask = np.abs(win - plate_rgb).max(axis=2) <= PILL_RGB
        # Ahem menutup pill hampir penuh: sisa plate hanya garis tepi tipis,
        # jadi gerbangnya kecil (fraksi area), bukan CAPTION_MIN_PX.
        if mask.sum() >= max(20, int(0.02 * mask.size)):
            # Hanya baris yang membentang selebar pill: artwork plate di atas
            # rect (`beach_day` pasir putih) tidak boleh menyeret pusatnya.
            ry0, ry1 = _pill_rows(mask, 0.6 * (x1 - x0 + 1))
            if ry0 is None:
                ry0, ry1 = 0, mask.shape[0] - 1
            band = mask[ry0:ry1 + 1]
            ys, xs = np.nonzero(band)
            bx0, bx1 = xs.min(), xs.max()
            by0, by1 = ry0 + ys.min(), ry0 + ys.max()
            out.update({
                "pill": round(float(band.mean()), 4),
                "pill_w": round(float((bx1 - bx0 + 1) * k), 1),
                "pill_h": round(float((by1 - by0 + 1) * k), 1),
                # Pusat bbox pill: dipakai `caption.rel`. Pada render Ahem
                # plate yang tersisa hanya sisa di tepi glyph, jadi angka ini
                # ikut font — sama seperti `cy`, bukan verdict absolut.
                "pill_cy": round(float((y0 + (by0 + by1) / 2.0) * k), 1),
                # Pill dianggap ada bila menutup sebagian besar lebar rect.
                "present": bool((bx1 - bx0 + 1) >= 0.6 * (x1 - x0 + 1)),
            })
            win = win[by0:by1 + 1, bx0:bx1 + 1]
            x0, y0 = x0 + bx0, y0 + by0
    if out["present"]:
        # Di dalam pill teks = piksel yang bukan plate. Warna terbanyak tidak
        # dipakai: Ahem menutup sebagian besar pill, jadi "terbanyak" = teks.
        m = np.abs(win - plate_rgb).max(axis=2) > PILL_RGB
    else:
        uniq, counts = np.unique(win.reshape(-1, 3), axis=0, return_counts=True)
        bg = uniq[int(np.argmax(counts))]
        m = np.abs(win - bg).max(axis=2) > base.COLOR_TOL
    n = int(m.sum())
    out["n"] = n
    # Ambang piksel teks: di dalam pill, `CAPTION_MIN_PX` (100) terlalu kasar
    # untuk capture ref skala kecil — `beach_day` hanya 97 px teks walau
    # pill-nya jelas (teks putih tipis di atas pasir). Pakai fraksi luas pill;
    # terukur terendah 0,257 (ref), 0,67 (render Ahem).
    floor = max(20, int(0.05 * m.size)) if out["present"] else \
        legacy.CAPTION_MIN_PX
    if n >= floor:
        ys, xs = np.nonzero(m)
        out.update({
            "cx": round(float((xs.mean() + x0) * k), 1),
            "cy": round(float((ys.mean() + y0) * k), 1),
            "h": round(float((ys.max() - ys.min() + 1) * k), 1),
            "color": [round(float(v), 1) for v in win[m].mean(axis=0)],
        })
    return out


def pair_metrics(ref_px, our_px, k_ref, k_our, design, layout, skin):
    """Piksel asing strip band + metrik caption untuk satu pasangan."""
    header, footer = band_rects(design, layout, skin)
    band_rgb = base.hex_rgb(skin.get("background"), (255, 255, 255))
    caption = resolved_caption(layout, skin)
    skip = None
    if caption:
        skip = (caption["x"], caption["y"],
                caption["x"] + caption["width"],
                caption["y"] + caption["height"])
    out = {"sticker": {}, "caption": {}, "frame": {}, "frame_share": {}}
    sides = (("ref", ref_px, k_ref), ("ours", our_px, k_our))
    for name, rect in (("header", header), ("footer", footer)):
        for side, px, k in sides:
            out["sticker"].setdefault(name, {})[side] = foreign_share(
                px, k, rect, band_rgb, skip)
    pos_hint = None
    if caption:
        pos_hint = (caption["x"] + caption["width"] / 2,
                    caption["y"] + caption["height"] / 2)
    for side, px, k in sides:
        pos = None
        if caption and caption.get("width") and caption.get("height"):
            pos = pill_position(px, k, skin, caption["width"],
                                caption["height"], pos_hint)
        out["caption"][side] = caption_metrics(px, k, skin, caption, pos)
    window_h, window_f = band_windows(design, layout, skin)
    for name, rect in (("header", window_h), ("footer", window_f)):
        for side, px, k in sides:
            # Tanpa `skip`: bbox band yang dipotong rect caption berubah
            # jadi sliver (artwork footer skin tema duduk di bawah pill),
            # sehingga verdict frame ikut goyang oleh posisi pill. Posisi
            # pill dinilai terpisah oleh `caption.pill_pos_*`.
            out["frame"].setdefault(name, {})[side] = band_bbox(
                px, k, rect, band_rgb, canvas=design)
            out["frame_share"].setdefault(name, {})[side] = foreign_share(
                px, k, rect, band_rgb)
    return out


def compare_row(name, r, o, tol):
    delta = None if r is None or o is None else abs(r - o)
    return {
        "metric": name,
        "ref": r,
        "ours": o,
        "delta": None if delta is None else round(delta, 4),
        "tol": tol,
        "ok": delta is None or tol is None or delta <= tol,
    }


def band_windows(design, layout, skin):
    """Rect jendela artwork band: setebal band authored skin, bukan celah slot.

    `band_rects` mengikuti celah antar slot (untuk metrik piksel asing yang
    lama) — di layout wide celah itu cuma 29,6 design sementara artwork
    header-nya 185 design × art 0,5 = 92,5, jadi bbox band terpotong di
    tengah artwork dan verdict x hanya mengukur 1-2 piksel teratas. Jendela
    di sini memakai tebal band authored (`bands.header`/`bands.footer` ×
    `art`), yaitu wilayah tempat artwork band benar-benar digambar.
    """
    bands = skin.get("bands")
    if not isinstance(bands, dict):
        return None, None
    width, height = float(design[0]), float(design[1])
    dw = float(bands.get("designWidth") or width)
    dh = float(bands.get("designHeight") or height)
    dxx, dyy = width / dw, height / dh
    art = min(dxx, 1.5 * dyy)
    header_b = float(bands.get("header") or 0) * art
    footer_b = float(bands.get("footer") or 0) * art
    header = (0.0, 0.0, width, min(height, header_b)) if header_b > 0 else None
    footer = ((0.0, max(0.0, height - footer_b), width, height)
              if footer_b > 0 else None)
    return header, footer


def frame_rows(metrics, design):
    """Baris verdict frame band: defisit piksel + bbox artwork per sisi.

    `sticker.foreign_<band>` lama hanya menangkap render yang MENAMBAH
    artwork (surplus). Kelas cacat wide yang lolos di §20/§21 justru
    kebalikannya: artwork band tidak tergambar / tergeser keluar kanvas,
    jadi strip kita kosong. `frame.<band>_deficit` = share ref - share
    render (cermin surplus), dan `frame.<band>.<axis>` membandingkan bbox
    piksel non-background strip itu di unit design.
    """
    rows = []
    if not design:
        return rows
    cw, ch = float(design[0]), float(design[1])
    for name, pair in (metrics.get("frame_share") or {}).items():
        r, o = pair.get("ref"), pair.get("ours")
        deficit = None if r is None or o is None else round(r - o, 4)
        rows.append({
            "metric": f"frame.{name}_deficit",
            "ref": r,
            "ours": o,
            "delta": deficit,
            "tol": FOREIGN_TOL,
            "ok": deficit is None or deficit <= FOREIGN_TOL,
        })
    for name, pair in (metrics.get("frame") or {}).items():
        r, o = pair.get("ref"), pair.get("ours")
        if r is None and o is None:
            rows.append({"metric": f"frame.{name}", "ref": None, "ours": None,
                         "delta": None, "tol": None, "ok": True})
            continue
        for axis in ("x0", "x1", "w"):
            rows.append(_axis_row(f"{name}.{axis}",
                                  None if r is None else r[axis],
                                  None if o is None else o[axis],
                                  round(0.05 * cw, 1)))
        for axis in ("y0", "y1", "h"):
            rows.append(_axis_row(f"{name}.{axis}",
                                  None if r is None else r[axis],
                                  None if o is None else o[axis],
                                  round(0.05 * ch, 1)))
    return rows


def _axis_row(name, r, o, tol):
    if r is None or o is None:
        # Satu sisi punya artwork band, satunya tidak: strip hilang seluruhnya
        # (mis. footer wide yang tergambar di luar kanvas).
        return {"metric": f"frame.{name}", "ref": r, "ours": o,
                "delta": None, "tol": tol, "ok": False}
    return compare_row(f"frame.{name}", r, o, tol)


def rows_for(metrics, caption_rect=None, design=None):
    """Baris metrik: strip band dinilai; caption relatif yang jadi verdict."""
    rows = []
    for name, pair in metrics["sticker"].items():
        r, o = pair.get("ref"), pair.get("ours")
        if r is None and o is None:
            rows.append({"metric": f"sticker.foreign_{name}", "ref": None,
                         "ours": None, "delta": None, "tol": None,
                         "ok": True})
            continue
        surplus = None if r is None or o is None else round(o - r, 4)
        rows.append({
            "metric": f"sticker.foreign_{name}",
            "ref": r,
            "ours": o,
            "delta": surplus,
            # Verdict: render tidak menambah objek asing di strip.
            "tol": FOREIGN_TOL,
            "ok": surplus is None or surplus <= FOREIGN_TOL,
        })
    rows.extend(frame_rows(metrics, design))
    cr, co = metrics["caption"].get("ref"), metrics["caption"].get("ours")
    if cr is None or co is None:
        rows.append({"metric": "caption",
                     "ref": "tidak terdeteksi" if cr is None else cr.get("cy"),
                     "ours": "tidak terdeteksi" if co is None else co.get("cy"),
                     "delta": None, "tol": None, "ok": True})
        return rows
    rows.append({
        "metric": "caption.pill",
        "ref": cr["present"],
        "ours": co["present"],
        "delta": None if cr["present"] == co["present"]
        else 1,
        "tol": None,
        # Kehadiran pill, bukan fill-fraction: Ahem menutup pill kita.
        "ok": cr["present"] == co["present"],
    })
    for key in ("pill_w", "pill_h"):
        r, o = cr[key], co[key]
        rows.append({"metric": f"caption.{key}", "ref": r, "ours": o,
                     "delta": None if not r and not o
                     else round(abs(r - o), 1), "tol": None, "ok": True})
    # Verdict posisi pill: bbox dari seluruh kanvas, bukan `cy`/`pill_cy`
    # yang ikut metrik font/window rect. Skin tanpa `plate` tidak punya pill
    # di kedua sisi, jadi barisnya dinonaktifkan (ok=True) secara eksplisit.
    for key, tol in (("pos_cy", round(0.05 * float(design[1]), 1)
                      if design else None),
                     ("pos_cx", round(0.05 * float(design[0]), 1)
                      if design else None)):
        metric = "caption.pill_pos_y" if key == "pos_cy" else "caption.pill_pos_x"
        r, o = cr.get(key), co.get(key)
        if r is None and o is None:
            rows.append({"metric": metric, "ref": None, "ours": None,
                         "delta": None, "tol": tol, "ok": True})
        elif r is None or o is None:
            rows.append({"metric": metric,
                         "ref": "tidak terdeteksi" if r is None else r,
                         "ours": "tidak terdeteksi" if o is None else o,
                         "delta": None, "tol": tol, "ok": False})
        else:
            rows.append(compare_row(metric, r, o, tol))
    # Posisi absolut `cy` ikut metrik font (ref memakai font app, render test
    # memakai Ahem): informasi saja. Verdict dipindah ke posisi RELATIF
    # terhadap pusat rect caption yang sama di kedua sisi.
    if "cy" in cr and "cy" in co:
        rows.append({"metric": "caption.cy", "ref": cr["cy"], "ours": co["cy"],
                     "delta": round(abs(cr["cy"] - co["cy"]), 1),
                     "tol": None, "ok": True})
    else:
        rows.append({"metric": "caption.cy", "ref": cr.get("cy"),
                     "ours": co.get("cy"), "delta": None, "tol": None,
                     "ok": True})
    if caption_rect and "layout_cy" in caption_rect:
        # Informasi, bukan verdict: dua acuan posisi pill (layout vs skin)
        # dilaporkan berdampingan. Konfliknya diukur di CATATAN; yang
        # mengikat tetap `caption.pill_pos_*` (ref vs render).
        rows.append({
            "metric": "caption.anchor",
            "ref": round(float(caption_rect["layout_cy"]), 1),
            "ours": round(float(caption_rect["skin_cy"]), 1),
            "delta": round(abs(float(caption_rect["layout_cy"])
                               - float(caption_rect["skin_cy"])), 1),
            "tol": None,
            "ok": True,
        })
    if caption_rect:
        # Posisi absolut pill app asli TIDAK dapat direproduksi oleh satu
        # aturan: `cy − base` (base = (designH − footer + caption.y) · dyy)
        # tersebar −2,4..−22,0 untuk layout berbeda, dan tinggi pill ref
        # 35,6..50,0 pada font yang sama. Karena itu verdict memakai yang
        # dikendalikan kode: teks terhadap pusat pill SISI ITU SENDIRI.
        # Derau terukur ref-vs-render 0,0..3,8 (Ahem vs font asli).
        tol = round(0.15 * float(caption_rect["height"]), 1)
        has_pill = cr["present"] and co["present"]
        if has_pill and "cy" in cr and "cy" in co:
            cr_rel = round(cr["cy"] - cr["pill_cy"], 1)
            co_rel = round(co["cy"] - co["pill_cy"], 1)
            rows.append(compare_row("caption.rel", cr_rel, co_rel, tol))
        else:
            # Tanpa pill kedua sisi (film_roll, starry_night): tidak ada
            # acuan pill, jadi verdict relatif tidak berlaku. Angka mentah
            # tetap dilaporkan di `caption.cy`.
            rows.append({"metric": "caption.rel", "ref": None, "ours": None,
                         "delta": None, "tol": tol, "ok": True})
        # Informasi: offset terhadap pusat RECT caption (dipakai untuk
        # diagnosis pill vs rect, bukan verdict).
        center = (float(caption_rect["y"])
                  + float(caption_rect["height"]) / 2)
        ref_rect_rel = None if "cy" not in cr else round(cr["cy"] - center, 1)
        our_rect_rel = None if "cy" not in co else round(co["cy"] - center, 1)
        rows.append({"metric": "caption.rel_rect", "ref": ref_rect_rel,
                     "ours": our_rect_rel,
                     "delta": None if ref_rect_rel is None
                     or our_rect_rel is None
                     else round(abs(ref_rect_rel - our_rect_rel), 1),
                     "tol": None, "ok": True})
    for key in ("cx", "h"):
        r, o = cr.get(key), co.get(key)
        rows.append({"metric": f"caption.{key}", "ref": r, "ours": o,
                     "delta": None if r is None or o is None
                     else round(abs(r - o), 1),
                     "tol": None, "ok": True})
    if "color" in cr and "color" in co:
        dc = float(np.abs(np.array(cr["color"]) - np.array(co["color"])).max())
        rows.append({"metric": "caption.color", "ref": cr["color"],
                     "ours": co["color"], "delta": round(dc, 1), "tol": None,
                     "ok": True})
    return rows


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--ref", default=os.path.join(ROOT, "ref_layout_themes"))
    ap.add_argument("--ours", required=True,
                    help="direktori places/<layout>/<skin>/editor.png")
    ap.add_argument("--skins", default="")
    ap.add_argument("--layouts", default="")
    ap.add_argument("--json", default="")
    args = ap.parse_args(argv)

    templates = base.load_templates()
    skins = load_themes()
    index = legacy.load_index(args.ref)
    only_skins = {s for s in args.skins.split(",") if s}
    only_layouts = {s for s in args.layouts.split(",") if s}
    report = {"ref": args.ref, "ours": args.ours, "pairs": {}}
    for layout_id, entry in index.items():
        if only_layouts and layout_id not in only_layouts:
            continue
        layout = templates.get(layout_id)
        if layout is None:
            continue
        design = (float(layout["canvas"]["width"]),
                  float(layout["canvas"]["height"]))
        for sid, sentry in (entry.get("skins") or {}).items():
            if only_skins and sid not in only_skins:
                continue
            if sentry.get("status") != "ok" or not sentry.get("canvas_rect"):
                report["pairs"][f"{layout_id}/{sid}"] = {
                    "status": sentry.get("status") or "belum tercapai"}
                continue
            skin = skins.get(sid)
            if skin is None:
                report["pairs"][f"{layout_id}/{sid}"] = {
                    "status": "skin tidak ada di themes.json"}
                continue
            ref_file = os.path.join(ROOT, sentry["path"])
            our_file = os.path.join(args.ours, layout_id, sid, "editor.png")
            if not os.path.exists(ref_file) or not os.path.exists(our_file):
                report["pairs"][f"{layout_id}/{sid}"] = {
                    "status": "berkas tidak ada",
                    "ref": os.path.exists(ref_file),
                    "ours": os.path.exists(our_file)}
                continue
            box = legacy.canvas_box(sentry["canvas_rect"], design)
            ref_px, k_ref = legacy.crop_canvas(ref_file, design, box)
            our_px, k_our = legacy.crop_canvas(our_file, design)
            metrics = pair_metrics(ref_px, our_px, k_ref, k_our, design,
                                   layout, skin)
            rows = rows_for(metrics, resolved_caption(layout, skin), design)
            fails = [r["metric"] for r in rows if not r["ok"]]
            report["pairs"][f"{layout_id}/{sid}"] = {
                "status": "ok",
                "k_ref": round(k_ref, 3),
                "k_ours": round(k_our, 3),
                "rows": rows,
                "fails": fails,
            }
            pill = next((r for r in rows if r["metric"] == "caption.pill"), {})
            cy = next((r for r in rows if r["metric"] == "caption.cy"), {})
            print(f"{layout_id}/{sid:22s} "
                  f"pill {pill.get('ref')}/{pill.get('ours')} "
                  f"cy {cy.get('ref')}/{cy.get('ours')} "
                  f"{'cacat: ' + ', '.join(fails) if fails else 'sesuai'}")
    ok = sum(1 for p in report["pairs"].values() if p.get("status") == "ok")
    bad = sum(1 for p in report["pairs"].values() if p.get("fails"))
    print(f"{ok} pasangan terukur, {bad} cacat")
    if args.json:
        with open(args.json, "w", encoding="utf-8") as f:
            json.dump(report, f, indent=2, ensure_ascii=False)
        print(f"json -> {args.json}")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
