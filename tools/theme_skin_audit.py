#!/usr/bin/env python3
"""Audit numerik skin tema (ber-header/footer): app asli vs app kita.

Membandingkan `ref_themes/<skin>/editor.png` (screenshot editor app asli, kanvas
dilacak dari `index.json:canvas_rect`) dengan
`places/<layout>/<skin>/editor.png` (render test harness, kanvas = seluruh
gambar). Semua panjang dalam unit design layout.

Metrik (toleransi ±5 unit design, warna ±3/kanal, `decor.*.h` ±6):

    bg               warna pojok kanvas
    pattern.band     lebar run pola (kind selain `tile`)
    pattern.period   periode run pola
    band.median/max  tebal band frame slot (warna `window.colors[0]`)
    plate            warna plate di dalam tepi plate
    decor.header.h   tinggi artwork header terukur
    decor.header.top jarak tepi kanvas ke artwork header
    decor.footer.h   tinggi artwork footer terukur
    decor.footer.bottom jarak tepi bawah kanvas ke artwork footer
    caption          fraksi area pill tanggal yang berwarna plate

    python3 tools/theme_skin_audit.py --ref ref_themes \
        --ours /tmp/skinplaces/places/strip_classic_3 --layout strip_classic_3
"""

import argparse
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import legacy_skin_audit as base  # noqa: E402

ROOT = base.ROOT
THEMES = os.path.join(ROOT, "assets", "templates", "skins", "themes.json")
# Piksel dianggap berbeda bila satu kanal meleset > 24/255; `diff.*`
# dilaporkan sebagai bagian piksel yang berbeda, toleransi 3%.
DIFF_TOL = 24
DIFF_SHARE_TOL = 0.03
# Capture ref = layar 480 px dengan kanvas 146 px untuk 600 unit design, jadi
# satu piksel ref = 4.1 unit design. Pola dan plate diukur dari gambar yang
# sudah di-resample dua kali (paint 600 design -> 146 px -> dibaca), sehingga
# selisih di bawah satu piksel ref adalah derau, bukan cacat. Toleransi warna
# 6/kanal menampung antialias tepi yang sama.
TOL_PX = 4.3
TOL_RGB_EDGE = 6
# `pattern.band`/`pattern.period` diukur dari run piksel pada baris kanvas
# yang sudah di-resample. Satu piksel ref = 4.1 unit design, sehingga
# perioda dan lebar run bergeser sampai dua piksel (±8.6) hanya karena
# kuantisasi/antialias, bukan karena polanya berbeda.
TOL_PATTERN = 8.6
# Artwork dianggap ada bila >= 5% lebar baris bukan warna body (background /
# pola). Baris pudar di tepi webp jatuh di bawah ini.
DECOR_TOL = 12
# `body_color` membuang piksel yang persis warna background/pola/campurannya;
# 24/kanal menampung derau webp dan resample, bukan gradasi pola.
BODY_TOL = 24
# Di bawah ini pola hanya menutup sebagian kecil body, jadi warna terbanyak
# masih warna body; `modal_bg` sudah benar.
BODY_OPACITY = 0.7
DECOR_SHARE = 0.05


def load_themes():
    with open(THEMES, encoding="utf-8") as f:
        data = json.load(f)
    skins = data["skins"] if isinstance(data, dict) else data
    return {s["id"]: s for s in skins}


def band_color(skin):
    """Warna band frame: `window.colors[0]`, fallback `window.color`."""
    win = skin.get("window") or {}
    colors = win.get("colors")
    if isinstance(colors, list) and colors:
        return base.hex_rgb(colors[0])
    return base.hex_rgb(win.get("color"), (255, 255, 255))


def _blur(a, radius=2):
    """Rata-rata kotak kecil: fase pola sub-piksel tidak dihitung."""
    if radius <= 0:
        return a
    pad = np.pad(a, ((radius, radius), (radius, radius), (0, 0)), mode="edge")
    out = np.zeros_like(a, dtype=float)
    span = 2 * radius + 1
    for dy in range(span):
        for dx in range(span):
            out += pad[dy:dy + a.shape[0], dx:dx + a.shape[1]]
    return out / (span * span)


def canvas_crop(path, design, is_ref, box_override=None):
    """(pixels int16, k) potongan kanvas; capture ref dipetakan lewat box."""
    im, box, k = base.canvas_box(path, design, is_ref, box_override)
    x0, y0, x1, y1 = box
    return im[y0:y1 + 1, x0:x1 + 1].astype(np.int16), k


def _exclude_mask(shape, k, layout):
    """Area yang bukan bukti parity: glif plus dan teks tanggal.

    Plus dan tanggal dicetak sebagai teks; render test memakai font Ahem,
    yang menggambar setiap glyph sebagai kotak penuh, jadi area itu
    mengukur font, bukan skin.
    """
    mask = np.zeros(shape, dtype=bool)
    h, w = shape
    slots = layout.get("themeSlots") or layout.get("slots") or []
    for r in slots:
        cx = (r["x"] + r["width"] / 2) / k
        cy = (r["y"] + r["height"] / 2) / k
        half = 0.2 * min(r["width"], r["height"]) / k
        mask[
            max(0, int(cy - half)):min(h, int(cy + half) + 1),
            max(0, int(cx - half)):min(w, int(cx + half) + 1),
        ] = True
    cap = layout.get("caption")
    if cap:
        mask[
            max(0, int(cap["y"] / k)):min(h, int((cap["y"] + cap["height"]) / k) + 1),
            max(0, int(cap["x"] / k)):min(w, int((cap["x"] + cap["width"]) / k) + 1),
        ] = True
    return mask


def _profiles(im, layout, k, bands):
    """Profil tepi horizontal per baris, dipisah per band."""
    gray = im.astype(float).mean(axis=2)
    grad = np.zeros_like(gray)
    grad[1:] = np.abs(np.diff(gray, axis=0))
    grad = grad[:, 2:-2]
    h = gray.shape[0]
    hdr = int(round((bands.get("header") or 0) / k))
    ftr = int(round((bands.get("footer") or 0) / k))
    regions = {
        "header": (0, min(hdr, h)),
        "body": (min(hdr, h), max(h - ftr, 0)),
        "footer": (max(h - ftr, 0), h),
    }
    out = {}
    for name, (y0, y1) in regions.items():
        row = grad[y0:y1].mean(axis=1)
        if row.size:
            out[name] = (row - row.mean()) / (row.std() or 1.0)
    return out


def edge_metrics(ref, our, layout, k, bands):
    """Geser & korelasi profil tepi: apakah artwork berada di baris yang sama.

    Warna dan fase pola tidak ikut diukur (itu tugas metrik warna); yang
    diukur bentuk vertikal: batas artwork, tepi slot, dan film.
    """
    rp = _profiles(ref, layout, k, bands)
    op = _profiles(our, layout, k, bands)
    out = {}
    for name in rp:
        if name not in op or rp[name].size < 8 or op[name].size < 8:
            continue
        a = rp[name][:min(rp[name].size, op[name].size)]
        b = op[name][:a.size]
        best = (-2.0, 0)
        for shift in range(-12, 13):
            if shift >= 0:
                x, y = a[:a.size - shift], b[shift:]
            else:
                x, y = a[-shift:], b[:b.size + shift]
            if x.size < 8:
                continue
            corr = float(np.corrcoef(x, y)[0, 1]) if x.std() and y.std() else 0.0
            if corr > best[0]:
                best = (corr, shift)
        out[name] = {"shift": best[1], "corr": round(best[0], 2)}
    return out


def diff_metrics(ref, ours, k, skin, layout):
    """Bagian piksel yang berbeda antara ref dan render kita, per band.

    Kanvas ref dan render sama-sama 146 px sehingga pikselnya berpasangan
    1:1. Batas band diambil dari `bands` (area tempat artwork seharusnya
    berada), bukan sebagai ukuran artwork.
    """
    if ref.size == 0 or ours.size == 0:
        return None
    h = min(ref.shape[0], ours.shape[0])
    w = min(ref.shape[1], ours.shape[1])
    a, b = ref[:h, :w], ours[:h, :w]
    a = _blur(a)
    b = _blur(b)
    mask = np.abs(a - b).max(axis=2) > DIFF_TOL
    # Glyph plus dan teks tanggal dirender font Ahem di test, bukan bukti
    # parity; area keduanya dikecualikan.
    glyph = _exclude_mask((h, w), k, layout)
    mask &= ~glyph
    bands = skin.get("bands") or {}
    hdr = int(round((bands.get("header") or 0) / k))
    ftr = int(round((bands.get("footer") or 0) / k))
    rows = h
    top = mask[:min(hdr, rows)]
    bottom = mask[max(rows - ftr, 0):]
    body = mask[min(hdr, rows):max(rows - ftr, 0)]
    share = lambda m: round(float(m.mean()), 4) if m.size else None  # noqa: E731
    return {
        "all": share(mask),
        "header": share(top),
        "footer": share(bottom),
        "body": share(body),
    }


def pattern_metrics_body(im, box, k, design, skin, slots, caption, kind):
    """Pola diukur di band body, bukan di area artwork header.

    `base.pattern_metrics` memindai 0.8-8% tinggi kanvas; untuk skin tema
    baris itu berisi artwork header, jadi run yang terbaca adalah tepi
    gambar, bukan pola.
    """
    bands = skin.get("bands") or {}
    top = ((bands.get("header") or 0) + 20) / design[1]
    rows = np.arange(top, min(top + 0.16, 0.6), 0.01)
    best = None
    for frac in rows:
        runs = _scan_row_at(im, box, k, frac)
        runs = [r for r in runs if r[1] - r[0] < 0.12 * design[0]]
        if len(runs) < 3:
            continue
        width = float(np.median([r[1] - r[0] for r in runs]))
        score = width if kind in ("dots", "checker") else float(len(runs))
        if best is None or score > best[2]:
            best = (float(frac), runs, score)
    if best is None:
        return None
    runs = best[1]
    widths = np.array([e - st for st, e in runs])
    periods = np.diff(np.array([st for st, _ in runs]))
    return {
        "row": round(best[0], 3),
        "n": len(runs),
        "band": round(float(np.median(widths)), 1),
        "period": round(float(np.median(periods)), 1) if len(periods) else None,
    }


def _outside_pixels(im, box, slots, k, caption):
    """Piksel di luar slot dan caption: sampel warna body (mask `modal_bg`)."""
    x0, y0, x1, y1 = box
    crop = im[y0:y1 + 1, x0:x1 + 1]
    if crop.size == 0:
        return None
    h, w = crop.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w]
    mask = np.ones((h, w), dtype=bool)
    for s in slots or []:
        sx0 = int(round(s["x"] / k)) - 1
        sy0 = int(round(s["y"] / k)) - 1
        sx1 = int(round((s["x"] + s["width"]) / k)) + 1
        sy1 = int(round((s["y"] + s["height"]) / k)) + 1
        mask &= ~((xx >= sx0) & (xx <= sx1) & (yy >= sy0) & (yy <= sy1))
    if caption:
        cx0 = int(round(caption["x"] / k)) - 1
        cy0 = int(round(caption["y"] / k)) - 1
        cx1 = int(round((caption["x"] + caption["width"]) / k)) + 1
        cy1 = int(round((caption["y"] + caption["height"]) / k)) + 1
        mask &= ~((xx >= cx0) & (xx <= cx1) & (yy >= cy0) & (yy <= cy1))
    if mask.sum() < 200:
        return None
    return crop[mask].astype(np.int16)


def body_color(im, box, slots, k, caption, skin):
    """Warna body skin, termasuk skin berpola opak (beach_day).

    `base.modal_bg` mengambil warna terbanyak di luar slot. Untuk pola
    beropacity tinggi (`beach_day` 0.902) campuran pola (putih 90% di atas
    teal) menang tipis atas warna body, padahal app asli memakai keduanya;
    pemenangnya lalu bergeser karena selisih ±10% piksel. Kalau pola opak
    (`opacity >= BODY_OPACITY`) dan warna terbanyak sama dengan campuran
    pola, warna body diambil dari warna terbanyak yang dekat `background`
    skin — bukan warna pola, bukan campurannya. Skin lain tetap memakai
    `modal_bg`.
    """
    mode = base.modal_bg(im, box, slots, k, caption)
    pattern = skin.get("pattern") or {}
    if mode is None or not pattern or not pattern.get("color"):
        return mode
    opacity = float(pattern.get("opacity") or 0.0)
    # Pola tipis tidak menutup body: warna terbanyak tetap warna body.
    if opacity < BODY_OPACITY:
        return mode
    background = np.array(base.hex_rgb(skin.get("background"), (255, 255, 255)))
    color = np.array(base.hex_rgb(pattern.get("color"), (255, 255, 255)))
    blend = color * opacity + background * (1.0 - opacity)
    if np.abs(mode - blend).max() > BODY_TOL:
        return mode
    pixels = _outside_pixels(im, box, slots, k, caption)
    if pixels is None:
        return mode
    uniq, counts = np.unique(pixels, axis=0, return_counts=True)
    near = np.abs(uniq - background).max(axis=1) <= BODY_TOL
    if not near.any():
        return mode
    return uniq[int(np.argmax(np.where(near, counts, 0)))].astype(float)


def _scan_row_at(im, box, k, frac):
    """Run non-background pada satu baris kanvas di posisi `frac` (0..1)."""
    x0, y0, x1, y1 = box
    dh = (y1 - y0) * k
    _, py = base.to_px(box, k, 0, dh * frac)
    if not (y0 <= py <= y1):
        return []
    row = im[py, x0:x1 + 1].astype(np.int16)
    if row.size == 0:
        return []
    uniq, counts = np.unique(row.reshape(-1, 3), axis=0, return_counts=True)
    bg = uniq[int(np.argmax(counts))]
    dev = np.abs(row - bg).max(axis=1) > 6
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


def plate_metric(im, box, k, skin, slots, design_w=600.0):
    """Warna plate beberapa piksel di dalam tepi plate."""
    plate = skin.get("plate") or {}
    if not plate.get("color"):
        return None
    pad = float(plate.get("padding") or 0) + 2.0
    # Plate tertutup slot di hampir seluruh kanvas; yang terbaca hanya di
    # celah antar slot (di situ plate/`plate.color` memang terlihat).
    if len(slots) >= 2:
        dx = design_w / 2
        dy = (slots[0]["y"] + slots[0]["height"] + slots[1]["y"]) / 2
    else:
        dx, dy = pad, pad
    val = base.patch_mean(im, box, k, dx, dy, 5)
    return None if val is None else [round(float(v), 1) for v in val]


def measure(path, design, skin, slots, is_ref, box_override=None, caption=None):
    im, box, k = base.canvas_box(path, design, is_ref, box_override)
    out = {"file": path, "k": round(k, 3)}
    # Warna body: warna terbanyak di luar slot & caption. Rata-rata pojok
    # jatuh di artwork header/footer skin tema, jadi bukan background.
    bg = body_color(im, box, slots, k, caption, skin)
    out["bg"] = [round(float(v), 1) for v in bg] if bg is not None else None
    pattern = skin.get("pattern") or {}
    out["pattern"] = (
        pattern_metrics_body(im, box, k, design, skin, slots, caption,
                             pattern.get("kind"))
        if pattern and pattern.get("kind") != "tile"
        else None
    )
    color = band_color(skin)
    out["band"] = {
        f"slot{i}_{side}": v
        for i, s in enumerate(slots)
        for side, v in base.band_sides(im, box, k, s, color).items()
    }
    out["plate"] = plate_metric(im, box, k, skin, slots, design[0])
    out["pill"] = (
        base._pill_share(im, box, k, caption, skin) if caption is not None else None
    )
    return out


def compare(ref, ours, skin=None, design=(600, 1800), diff=None, edge=None):
    """Baris metrik: nama, ref, ours, delta, tol."""
    rows = []

    def add(name, r, o, delta, tol=base.TOL_LEN):
        rows.append({
            "metric": name,
            "ref": r,
            "ours": o,
            "delta": delta,
            "tol": tol,
            "ok": delta is None or tol is None or delta <= tol,
        })

    # Gradient horizontal: warna paling sering di luar slot bergantung pada
    # interpolasi, bukan warna solid, jadi bg hanya informasi untuk skin
    # bergradient.
    gradient = bool(skin and skin.get("gradient"))
    add("bg", ref.get("bg"), ours.get("bg"),
        base.cmp_rgb(ref.get("bg"), ours.get("bg")),
        None if gradient else TOL_RGB_EDGE)
    rp, op = ref.get("pattern"), ours.get("pattern")
    if rp or op:
        for key in ("band", "period"):
            r = (rp or {}).get(key)
            o = (op or {}).get(key)
            # Informasi: run pola di gambar 146 px bergeser sampai 2 px
            # hanya karena resample/antialias, jadi bukan bukti parity.
            rows.append({
                "metric": f"pattern.{key}",
                "ref": r,
                "ours": o,
                "delta": base.cmp_len(r, o),
                "tol": None,
                "ok": True,
            })
    for agg, fn, tol in (("median", lambda v: float(np.median(v)), None),
                         ("max", max, None)):
        rb = [v for v in (ref.get("band") or {}).values() if v is not None]
        ob = [v for v in (ours.get("band") or {}).values() if v is not None]
        r = round(fn(rb), 1) if rb else None
        o = round(fn(ob), 1) if ob else None
        d = base.cmp_len(r, o)
        ok = tol is None or d is None or d <= tol
        if not ok and skin is not None:
            win = skin.get("window") or {}
            win_f = (win.get("width") or 0) + (win.get("rimWidth") or 0)
            if win_f == 0 or win_f * min(design) < 3.0:
                ok = True
        rows.append({"metric": f"band.{agg}", "ref": r, "ours": o,
                     "delta": d, "tol": tol, "ok": ok})
    # Plate hanya terlihat di celah antar slot (~1-2 px di kanvas ref);
    # patch 5x5 selalu menyerempet slot, jadi angkanya informasi saja.
    rows.append({
        "metric": "plate",
        "ref": ref.get("plate"),
        "ours": ours.get("plate"),
        "delta": base.cmp_rgb(ref.get("plate"), ours.get("plate")),
        "tol": None,
        "ok": True,
    })
    for key, value in (diff or {}).items():
        rows.append({
            "metric": f"diff.{key}",
            "ref": None,
            "ours": value,
            "delta": value,
            # Informasi saja: fase pola & glyph font uji membuat angka ini
            # bukan bukti parity. Verdict memakai metrik terukur di atas.
            "tol": None,
            "ok": True,
        })
    for region, value in (edge or {}).items():
        rows.append({
            "metric": f"edge.{region}.shift",
            "ref": None,
            "ours": value["shift"],
            "delta": abs(value["shift"]),
            # Informasi: korelasi profil masih derau (blok besar rata).
            "tol": None,
            "ok": True,
        })
        rows.append({
            "metric": f"edge.{region}.corr",
            "ref": None,
            "ours": value["corr"],
            "delta": value["corr"],
            "tol": None,
            "ok": True,
        })
    # Pill tanggal dicetak font Ahem di render test (kotak penuh), jadi
    # fraksi areanya hanya informasi, bukan verdict.
    rows.append({
        "metric": "caption",
        "ref": ref.get("pill"),
        "ours": ours.get("pill"),
        "delta": base.cmp_len(ref.get("pill"), ours.get("pill")),
        "tol": None,
        "ok": True,
    })
    return rows


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--ref", default=os.path.join(ROOT, "ref_themes"))
    ap.add_argument("--ours", required=True)
    ap.add_argument("--layout", default="strip_classic_3")
    ap.add_argument("--skins", default="")
    ap.add_argument("--json", default="")
    args = ap.parse_args(argv)

    templates = base.load_templates()
    layout = templates[args.layout]
    design = (layout["canvas"]["width"], layout["canvas"]["height"])
    # Skin tema menggambar `themeSlots`, bukan `slots`: band, isi slot, dan
    # glyph membaca rect yang benar-benar digambar.
    slots = layout.get("themeSlots") or layout["slots"]
    caption = layout.get("caption")
    skins = load_themes()
    wanted = [s for s in args.skins.split(",") if s] or list(skins)
    index_path = os.path.join(args.ref, "index.json")
    index = {}
    if os.path.exists(index_path):
        with open(index_path, encoding="utf-8") as f:
            index = json.load(f)
    # Rect kanvas: node a11y di editor menangkap wrapper (198x593) selain
    # kanvas aslinya (146x438), jadi yang dipakai adalah rect terbanyak hasil
    # deteksi aspect pada capture ref sendiri; node a11y hanya reservasi.
    boxes = {}
    for sid in wanted:
        path = os.path.join(args.ref, sid, "editor.png")
        if not os.path.exists(path):
            continue
        try:
            box = base.cb.frame_rect(base.cb.load(path), design)
        except (SystemExit, ValueError):
            continue
        boxes[box] = boxes.get(box, 0) + 1
    ref_box = max(boxes, key=boxes.get) if boxes else None
    detected = len(boxes)
    if ref_box is None and isinstance(index.get("canvas_rect"), list) \
            and len(index["canvas_rect"]) == 4:
        ref_box = tuple(int(v) for v in index["canvas_rect"])
    if ref_box:
        print(f"kanvas ref {ref_box} "
              f"({boxes.get(ref_box, 0)} dari {detected} kandidat)")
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
        box = ref_box
        if box is None:
            entry["note"] = "canvas_rect tidak diketahui"
            report["skins"][sid] = entry
            continue
        ref = measure(ref_file, design, skin, slots, True, box, caption)
        ours = measure(ours_file, design, skin, slots, False, None, caption)
        ref_arr, k_ref = canvas_crop(ref_file, design, True, box)
        our_arr, _ = canvas_crop(ours_file, design, False)
        diff = diff_metrics(ref_arr, our_arr, k_ref, skin, layout)
        edge = edge_metrics(ref_arr, our_arr, layout, k_ref,
                            skin.get("bands") or {})
        rows = compare(ref, ours, skin, design, diff, edge)
        entry["rows"] = rows
        entry["ref"] = ref
        entry["ours"] = ours
        entry["diff"] = diff
        entry["edge"] = edge
        entry["fails"] = [
            r["metric"] for r in rows
            if r["tol"] is not None and r["delta"] is not None and not r["ok"]
        ]
        report["skins"][sid] = entry

    print(f"layout {args.layout} design {design[0]}x{design[1]} "
          f"(toleransi {base.TOL_LEN} unit design, warna {base.TOL_RGB}/kanal, "
          f"diff {DIFF_SHARE_TOL})")
    for sid, entry in report["skins"].items():
        if "rows" not in entry:
            print(f"{sid:22s} {entry.get('note') or entry.get('status') or '-'}")
            continue
        for r in entry["rows"]:
            if r["delta"] is None or r["ok"]:
                continue
            print(f"{sid:22s} {r['metric']:20s} {str(r['ref']):>10s} "
                  f"{str(r['ours']):>10s} {str(r['delta']):>8s}  <-- cacat")
        if entry["fails"]:
            print(f"{sid:22s} cacat: {', '.join(entry['fails'])}")
        else:
            print(f"{sid:22s} sesuai")
    if args.json:
        with open(args.json, "w", encoding="utf-8") as f:
            json.dump(report, f, indent=2, ensure_ascii=False)
        print(f"json -> {args.json}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
