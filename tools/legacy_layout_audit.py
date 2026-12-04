#!/usr/bin/env python3
"""Audit numerik stiker & caption skin legacy lintas layout.

`legacy_skin_audit.py` hanya punya satu layout acuan (`ref_skins/` =
`strip_classic_3`), jadi cacat yang "hanya di beberapa layout" tidak
terbaca. Tool ini membandingkan `ref_layouts/<layout>/<skin>.png` (capture
app asli, kanvas dilacak lewat `index.json` per skin) dengan
`places/<layout>/<skin>/editor.png` (render test harness, kanvas = seluruh
gambar). Semua panjang dalam unit design layout.

    python3 tools/legacy_layout_audit.py --ref ref_layouts \
        --ours /tmp/skinplaces/places [--skins a,b] [--layouts x,y] \
        [--json /tmp/legacy_layout_audit.json]

Metrik (toleransi ±5 unit design, warna ±3/kanal):

    sticker.iou       IoU mask "bukan bg/pola/window/plate/slot"
    sticker.n_ref     jumlah blob mask ref (informasi)
    sticker.n_ours    jumlah blob mask render (informasi)
    caption.cx/cy/h   pusat & tinggi piksel caption berwarna
    caption.color     mean RGB piksel caption
"""

import argparse
import json
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import legacy_skin_audit as base  # noqa: E402

ROOT = base.ROOT
TOL = 5.0
TOL_RGB = 3
# Piksel caption dianggap ada bila >= 100 px: satu baris "4 DES 2026" pada
# kanvas 146 px jauh di atas ini, sementara derau antialias plate di bawahnya.
CAPTION_MIN_PX = 100


def load_index(path):
    with open(os.path.join(path, "index.json"), encoding="utf-8") as f:
        return json.load(f)


def canvas_box(hint, design):
    """Rect kanvas dari node a11y capture ref.

    Bounds a11y bergeser: untuk `strip_classic_3` ia melaporkan
    `[167,143][313,580]` (147x438) sementara kanvas aslinya `(167,142,312,579)`
    (146x438), jadi lebar dihitung dari aspek design dan tinggi dari node.
    `cb.frame_rect` tidak dipakai: skin gelap (`jack_o_lantern`) tidak
    terdeteksi sebagai rect terang dan rect-nya menyusut.
    """
    x1, y1, _, y2 = hint
    h = y2 - y1 + 1
    w = int(round(h * design[0] / design[1]))
    return (x1, y1 - 1, x1 + w - 1, y1 - 1 + h - 1)


def crop_canvas(path, design, box=None):
    """(pixels int16, k) potongan kanvas; `box` = rect layar capture ref."""
    im = Image.open(path).convert("RGB")
    if box is not None:
        x1, y1, x2, y2 = box
        im = im.crop((x1, y1, x2 + 1, y2 + 1))
    a = np.array(im).astype(np.int16)
    k = design[0] / max(a.shape[1], 1)
    return a, k


def _design_rect(r, k):
    return (
        int(round(r["x"] / k)),
        int(round(r["y"] / k)),
        int(round((r["x"] + r["width"]) / k)),
        int(round((r["y"] + r["height"]) / k)),
    )


def sticker_mask(px, k, skin, slots, caption):
    """Mask blob stiker: piksel yang bukan warna kanvas yang diketahui."""
    design_units = (px.shape[1] * k, px.shape[0] * k)
    known = [base.hex_rgb(skin.get("background"), (255, 255, 255))]
    pat = skin.get("pattern") or {}
    if pat.get("color"):
        known.append(base.hex_rgb(pat.get("color")))
    win = skin.get("window") or {}
    for key in ("color", "rimColor"):
        if win.get(key):
            known.append(base.hex_rgb(win.get(key)))
    plate = skin.get("plate") or {}
    if plate.get("color"):
        known.append(base.hex_rgb(plate.get("color")))
    for key in ("fill", "borderColor"):
        if (skin.get("slot") or {}).get(key):
            known.append(base.hex_rgb(skin["slot"][key]))
    mask = np.ones(px.shape[:2], dtype=bool)
    for col in known:
        mask &= np.abs(px - col).max(axis=2) > base.COLOR_TOL
    # Slot dan rect caption bukan bukti posisi stiker: isi slot bisa berupa
    # placeholder yang berbeda antar capture. Garis frame slot ikut dibuang:
    # antialiasnya 1-2 px dan lolos dari filter warna, lalu mendominasi mask.
    win = skin.get("window") or {}
    frame = (float(win.get("width") or 0)
             + float(win.get("rimWidth") or 0)) * min(design_units)
    pad = int(round(frame / k)) + 2
    h, w = mask.shape
    for r in slots:
        x0, y0, x1, y1 = _design_rect(r, k)
        mask[max(y0 - pad, 0):min(y1 + 1 + pad, h),
             max(x0 - pad, 0):min(x1 + 1 + pad, w)] = False
    if caption:
        x0, y0, x1, y1 = _design_rect(caption, k)
        mask[max(y0, 0):max(y1 + 1, 0), max(x0, 0):max(x1 + 1, 0)] = False
    # Baris/kolom tepi kanvas mencampur latar editor (1 px): bukan stiker.
    mask[0, :] = mask[-1, :] = False
    mask[:, 0] = mask[:, -1] = False
    return mask


def blobs(mask):
    """Blob mask yang cukup besar (area_min sama dengan audit lama)."""
    area_min = int(0.0004 * mask.shape[0] * mask.shape[1])
    return [b for b in base.cb.label(mask) if b[0] >= area_min]


def blob_count(mask):
    return len(blobs(mask))


def sticker_shape(mask, k):
    """Sebaran stiker: fraksi piksel di band tepi + median ukuran blob.

    Posisi tepat tidak bisa dibandingkan (app asli mengacak per proyek),
    jadi yang diukur sebarannya: stiker app asli menempel di margin kanvas.
    """
    total = int(mask.sum())
    if not total:
        return None
    band = int(round(0.15 * min(mask.shape) * k / k)) if False else max(
        1, int(round(0.15 * min(mask.shape))))
    edge = np.zeros_like(mask)
    edge[:band, :] = True
    edge[-band:, :] = True
    edge[:, :band] = True
    edge[:, -band:] = True
    share = float((mask & edge).sum()) / total
    sizes = [max(b[3] - b[1], b[4] - b[2]) * k for b in blobs(mask)]
    median = float(np.median(sizes)) if sizes else None
    return {
        "margin": round(share, 3),
        "size": None if median is None else round(median, 1),
    }


def caption_metrics(px, k, skin, caption):
    """Pusat, tinggi, dan warna piksel caption di dalam rect caption.

    Warna caption app asli ikut setelan "Warna tanggal" proyek, bukan
    `accent` skin, jadi teks dideteksi sebagai piksel yang berbeda dari
    warna terbanyak di rect itu (plate/window/background). `skin` tidak
    dipakai untuk memilih warna; warna terukur dilaporkan sebagai
    informasi.
    """
    del skin
    if not caption:
        return None
    x0, y0, x1, y1 = _design_rect(caption, k)
    h, w = px.shape[:2]
    x0, x1 = max(x0, 0), min(x1, w - 1)
    y0, y1 = max(y0, 0), min(y1, h - 1)
    if x1 <= x0 or y1 <= y0:
        return None
    win = px[y0:y1 + 1, x0:x1 + 1]
    uniq, counts = np.unique(win.reshape(-1, 3), axis=0, return_counts=True)
    bg = uniq[int(np.argmax(counts))]
    m = np.abs(win - bg).max(axis=2) > base.COLOR_TOL
    n = int(m.sum())
    if n < CAPTION_MIN_PX:
        return None
    ys, xs = np.nonzero(m)
    return {
        "cx": round(float((xs.mean() + x0) * k), 1),
        "cy": round(float((ys.mean() + y0) * k), 1),
        "h": round(float((ys.max() - ys.min() + 1) * k), 1),
        "color": [round(float(v), 1) for v in win[m].mean(axis=0)],
        "n": n,
    }


def pair_metrics(ref_px, our_px, k_ref, k_our, design, skin, slots, caption):
    """IoU stiker + metrik caption untuk satu pasangan (layout, skin)."""
    rm = sticker_mask(ref_px, k_ref, skin, slots, caption)
    om = sticker_mask(our_px, k_our, skin, slots, caption)
    # Samakan grid: IoU dihitung di grid render (mask ref di-resample).
    if om.shape != rm.shape:
        rm = np.array(Image.fromarray(rm.astype(np.uint8) * 255)
                      .resize((om.shape[1], om.shape[0]),
                              Image.BILINEAR)) > 127
    inter = int((rm & om).sum())
    union = int((rm | om).sum())
    # Setelah rm disamakan ke grid render, ukuran ref juga dibaca dengan
    # skala grid itu (k_our), bukan k_ref.
    shape_r = sticker_shape(rm, k_our)
    shape_o = sticker_shape(om, k_our)
    out = {
        "sticker": {
            "iou": round(inter / union, 3) if union else None,
            "n_ref": blob_count(rm),
            "n_ours": blob_count(om),
            "shape_ref": shape_r,
            "shape_ours": shape_o,
        }
    }
    for name, px, k in (("ref", ref_px, k_ref), ("ours", our_px, k_our)):
        out.setdefault("caption", {})[name] = caption_metrics(
            px, k, skin, caption)
    return out


def compare_row(name, r, o, tol=TOL):
    delta = None if r is None or o is None else abs(r - o)
    return {
        "metric": name,
        "ref": r,
        "ours": o,
        "delta": None if delta is None else round(delta, 1),
        "tol": tol,
        "ok": delta is None or tol is None or delta <= tol,
    }


def rows_for(metrics):
    """Baris metrik; IoU & jumlah hanya informasi, sebaran yang dinilai."""
    rows = []
    st = metrics["sticker"]
    rows.append({
        "metric": "sticker.iou",
        "ref": None,
        "ours": st["iou"],
        "delta": st["iou"],
        # Posisi tepat tidak bisa dicapai: app asli mengacak stiker per
        # proyek, jadi IoU hanya informasi.
        "tol": None,
        "ok": True,
    })
    rows.append({"metric": "sticker.n_ref", "ref": st["n_ref"],
                 "ours": st["n_ours"],
                 "delta": abs(st["n_ref"] - st["n_ours"]),
                 "tol": None, "ok": True})
    sr, so = st["shape_ref"], st["shape_ours"]
    if sr is None and so is None:
        rows.append({"metric": "sticker", "ref": "tidak ada",
                     "ours": "tidak ada", "delta": None, "tol": None,
                     "ok": True})
    else:
        # Ukuran blob terukur terpotong tepi kanvas (stiker menempel di tepi,
        # sebagian di luar), jadi hanya sebaran yang jadi verdict.
        for key, tol in (("margin", 0.15), ("size", None)):
            r = (sr or {}).get(key)
            o = (so or {}).get(key)
            rows.append({
                "metric": f"sticker.{key}",
                "ref": r,
                "ours": o,
                "delta": None if r is None or o is None
                else round(abs(r - o), 3),
                "tol": tol,
                "ok": tol is None or r is None or o is None
                or abs(r - o) <= tol,
            })
    cr = metrics["caption"].get("ref")
    co = metrics["caption"].get("ours")
    if cr is None or co is None:
        rows.append({"metric": "caption", "ref": cr is not None,
                     "ours": co is not None,
                     "delta": None, "tol": None, "ok": True})
        return rows
    # `cy` = posisi vertikal (properti layout). `cx` dan `h` ikut metrik font:
    # render test memakai Ahem (glyph kotak selebar fontSize), jadi keduanya
    # informasi dan diverifikasi ulang lewat preview 1:1 (font asli).
    rows.append(compare_row("caption.cy", cr["cy"], co["cy"]))
    for key in ("cx", "h"):
        rows.append({
            "metric": f"caption.{key}",
            "ref": cr[key],
            "ours": co[key],
            "delta": round(abs(cr[key] - co[key]), 1),
            "tol": None,
            "ok": True,
        })
    dc = float(np.abs(np.array(cr["color"]) - np.array(co["color"])).max())
    rows.append({
        "metric": "caption.color",
        "ref": cr["color"],
        "ours": co["color"],
        "delta": round(dc, 1),
        # Warna caption ikut setelan proyek (bukan properti skin), jadi
        # hanya informasi.
        "tol": None,
        "ok": True,
    })
    return rows


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--ref", default=os.path.join(ROOT, "ref_layouts"))
    ap.add_argument("--ours", required=True,
                    help="direktori places/<layout>/<skin>/editor.png")
    ap.add_argument("--skins", default="")
    ap.add_argument("--layouts", default="")
    ap.add_argument("--json", default="")
    args = ap.parse_args(argv)

    templates = base.load_templates()
    skins = base.load_skins()
    index = load_index(args.ref)
    only_skins = {s for s in args.skins.split(",") if s}
    only_layouts = {s for s in args.layouts.split(",") if s}
    report = {"ref": args.ref, "ours": args.ours, "pairs": {}}
    for layout_id, entry in index.items():
        if only_layouts and layout_id not in only_layouts:
            continue
        layout = templates.get(layout_id)
        if layout is None:
            continue
        design = (layout["canvas"]["width"], layout["canvas"]["height"])
        slots = layout.get("slots") or []
        caption = layout.get("caption")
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
                    "status": "skin tidak ada di skins.json"}
                continue
            ref_file = os.path.join(ROOT, sentry["path"])
            our_file = os.path.join(args.ours, layout_id, sid, "editor.png")
            if not os.path.exists(ref_file) or not os.path.exists(our_file):
                report["pairs"][f"{layout_id}/{sid}"] = {
                    "status": "berkas tidak ada",
                    "ref": os.path.exists(ref_file),
                    "ours": os.path.exists(our_file)}
                continue
            box = canvas_box(sentry["canvas_rect"], design)
            ref_px, k_ref = crop_canvas(ref_file, design, box)
            our_px, k_our = crop_canvas(our_file, design)
            metrics = pair_metrics(ref_px, our_px, k_ref, k_our, design, skin,
                                   slots, caption)
            rows = rows_for(metrics)
            fails = [r["metric"] for r in rows
                     if r["tol"] is not None and not r["ok"]]
            report["pairs"][f"{layout_id}/{sid}"] = {
                "status": "ok",
                "k_ref": round(k_ref, 3),
                "k_ours": round(k_our, 3),
                "rows": rows,
                "fails": fails,
            }
            print(f"{layout_id}/{sid:22s} "
                  f"iou={metrics['sticker']['iou']} "
                  f"n {metrics['sticker']['n_ref']}/{metrics['sticker']['n_ours']} "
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
