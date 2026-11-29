"""Verify thanksgiving audit coverage for both apps.
Usage: python3 verify_audit.py
For every layout id in the catalogue, finds the screenshot file in
ref_thanksgiving/ and audit_thanksgiving/ (by id substring match),
checks the thanksgiving skin is applied (maroon pixels in canvas band),
and prints a per-layout report + missing lists.
"""
import json
import glob
import os
import sys
from PIL import Image
import numpy as np

BASE = '/home/it-mobile/development/projects/jembooth'
CAT = json.load(open(f'{BASE}/assets/templates/templates.json'))


def skin_ok(path):
    """True when maroon thanksgiving bg covers a good chunk of canvas."""
    try:
        im = np.array(Image.open(path).convert('RGB')).astype(int)
    except Exception:
        return False
    h, w, _ = im.shape
    # central band where the canvas lives (avoid appbar/panel)
    zone = im[int(h*0.15):int(h*0.75), int(w*0.2):int(w*0.8), :]
    r, g, b = zone[:, :, 0], zone[:, :, 1], zone[:, :, 2]
    maroon = (r > 90) & ((r - g) > 35) & ((r - b) > 30)
    return maroon.mean() > 0.04


def find_file(directory, lid):
    cands = [f for f in glob.glob(f'{directory}/*.png')
             if lid.replace('_', '') in os.path.basename(f).replace('_', '')]
    # exclude obvious nav shots
    cands = [f for f in cands if not any(
        k in os.path.basename(f) for k in
        ('00_', '01_', '02_', '03_', '04_', '05_', '06_', '07_', '08_',
         'page', 'r0', 'r1', 'r2', 'r3', 'rb', 'bk', 'car', 'nav', 'pick',
         'sp', 'hh', 'orient', 'cur', 'ly', 'pk', 'pov', 'm1', 'm2', 'm3',
         'm4', 'm5', 'm6', 'm7', 'm8', 'pl', 'px', 'rg_', 'rh', 'rp',
         'sg_', 'si', 'sq', 't4', 't5', 't6', 't7', 'tw', 'wh', 'hs'))]
    return cands


def main():
    only = sys.argv[1:] or None
    missing, noskin = [], []
    total = 0
    for t in CAT['templates']:
        lid = t['id']
        cat = t.get('category')
        if only and cat not in only:
            continue
        total += 1
        for name, directory in (('REF', f'{BASE}/ref_thanksgiving'),
                                ('OUR', f'{BASE}/audit_thanksgiving')):
            found = find_file(directory, lid)
            if not found:
                missing.append(f'{cat}/{lid} [{name}]')
            elif len(found) > 1:
                print(f'DUP  {cat}/{lid} [{name}]: {found}')
                for f in found:
                    print(f'     {os.path.basename(f)} skin={skin_ok(f)}')
            else:
                ok = skin_ok(found[0])
                if not ok:
                    noskin.append(f'{cat}/{lid} [{name}]: {found[0]}')
    print(f'--- checked {total} layouts ---')
    print(f'MISSING ({len(missing)}):')
    for m in missing:
        print('  ', m)
    print(f'NO-SKIN ({len(noskin)}):')
    for m in noskin:
        print('  ', m)


if __name__ == '__main__':
    main()
