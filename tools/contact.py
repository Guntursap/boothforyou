#!/usr/bin/env python3
"""Side-by-side contact sheet: ref | shot | 3x |ref - shot|.

The 480x1080 original captures are resized to the shot's size (reported on
stdout) so the diff lines up pixel for pixel; the panels are laid out at
the shot's size, so the sheet is shot_width*3 x shot_height.

Usage: contact.py --ref ref.png --shot shot.png --out cmp.png
"""
import argparse
import sys

import numpy as np
from PIL import Image


def main(argv):
    ap = argparse.ArgumentParser()
    ap.add_argument("--ref", required=True)
    ap.add_argument("--shot", required=True)
    ap.add_argument("--out", required=True)
    a = ap.parse_args(argv)

    shot = Image.open(a.shot).convert("RGB")
    ref = Image.open(a.ref).convert("RGB")
    if ref.size != shot.size:
        print(f"resizing ref {ref.size} -> {shot.size}")
        ref = ref.resize(shot.size, Image.LANCZOS)

    r = np.asarray(ref, dtype=np.int16)
    s = np.asarray(shot, dtype=np.int16)
    diff = np.clip(np.abs(r - s) * 3, 0, 255).astype(np.uint8)
    changed = float((np.abs(r - s).max(axis=2) > 8).mean() * 100)

    w, h = shot.size
    out = Image.new("RGB", (w * 3, h))
    out.paste(ref, (0, 0))
    out.paste(shot, (w, 0))
    out.paste(Image.fromarray(diff), (w * 2, 0))
    out.save(a.out)
    print(f"wrote {a.out} ({out.size[0]}x{out.size[1]}), "
          f"{changed:.1f}% pixels differ")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
