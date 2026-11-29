"""Definitive coverage check with explicit filename->layout mapping."""
import json
import glob
import os
import numpy as np
from PIL import Image

BASE = '/home/it-mobile/development/projects/jembooth'
CAT = json.load(open(f'{BASE}/assets/templates/templates.json'))

# ref_thanksgiving friendly names -> layout id
REF_ALIAS = {
    'duo': 'strip_duo_2', 'bubble_duo': 'strip_duo_round_2',
    '01_editor': 'strip_classic_3', 'tall_trio': 'strip_portrait_3',
    'headline_strip': 'strip_header_3', 'bubble_strip': 'strip_round_3',
    'wide_trio': 'landscape_strip_3', 'spotlight_strip': 'strip_hero_3',
    'strip_hero_3': 'strip_hero_3',
    'zigzag_trio': 'strip_zigzag_3', 'tilted_trio': 'strip_tilt_3',
    'landscape_hero_3': 'landscape_hero_3',
    'photo_booth': 'strip_classic_4', 'headline_four': 'strip_header_4',
    'strip_hero_4': 'strip_hero_4', 'bubble_four': 'strip_round_4',
    'zigzag_four': 'strip_zigzag_4', 'strip_tilt_4': 'strip_tilt_4',
    'five_strip': 'strip_five_5', 'twin_six': 'strip_twin_6',
    'wide_four': 'landscape_strip_4', 'double_trio': 'strip_double_6',
    'double_strip': 'strip_double_8', 'twin_eight': 'strip_twin_8',
    'strip_twin_8': 'strip_twin_8',
    'quad_card': 'grid_quad_card_4',
    'sy_story': 'story_bleed_1',
    'sgle_fullbleed_1': 'single_bleed_1',
    'sgle_frame_1': 'single_frame_1',
    'sgle_soft_1': 'single_soft_1',
    'sgle_squareframe_1': 'single_square_frame_1',
    'sgle_circle_1': 'single_circle_1',
    'sgle_landscape_1': 'single_landscape_1',
    'sgle_square_bleed_1': 'single_square_bleed_1',
    'sgle_cover_1': 'single_magazine_1',
    'sgle_tilted_1': 'single_tilt_1',
    'sgle_gallerymat_1': 'single_mat_1',
    'sgle_postcard_1': 'single_postcard_1',
    'sgle_capsule_1': 'single_capsule_1',
    'sg_fullbleed_1': 'single_bleed_1',
    'sg_frame_1': 'single_frame_1',
    'sg_soft_1': 'single_soft_1',
    'sg_squareframe_1': 'single_square_frame_1',
    'sg_circle_1': 'single_circle_1',
    'sg_landscape_1': 'single_landscape_1',
    'sg_square_bleed_1': 'single_square_bleed_1',
    'sg_cover_1': 'single_magazine_1',
    'sg_tilted_1': 'single_tilt_1',
    'sg_gallerymat_1': 'single_mat_1',
    'sg_postcard_1': 'single_postcard_1',
    'sg_capsule_1': 'single_capsule_1',
    'polaroid_1': 'polaroid_1',
    'polaroid_mini_1': 'polaroid_mini_1',
    'polaroid_wide_1': 'polaroid_wide_1',
    'polaroid_duo_2': 'polaroid_duo_2',
    'polaroid_side_2': 'polaroid_side_2',
    'polaroid_mini_2': 'polaroid_mini_2',
    'polaroid_trio_3': 'polaroid_trio_3',
    'polaroid_stack_3': 'polaroid_stack_3',
    'polaroid_quad_4': 'polaroid_quad_4',
    'polaroid_six_6': 'polaroid_six_6',
    'po_mini': 'polaroid_mini_1',
    'po_mini_1': 'polaroid_mini_1',
    'po_mini_pair': 'polaroid_mini_2',
    'po_mini_v2': 'polaroid_mini_1',
    'po_polaroid': 'polaroid_1',
    'po_polaroid_1': 'polaroid_1',
    'all_layouts_picker': None,
}


def skin_ok(path):
    try:
        im = np.array(Image.open(path).convert('RGB')).astype(int)
    except Exception:
        return None
    h, w, _ = im.shape
    zone = im[int(h * 0.12):int(h * 0.75), int(w * 0.2):int(w * 0.8)]
    r, g, b = zone[:, :, 0], zone[:, :, 1], zone[:, :, 2]
    return bool((((r > 90) & ((r - g) > 35) & ((r - b) > 30))).mean() > 0.04)


JUNK = ('00_launch', '02_layout', '03_layout', '04_scroll', '05_scroll',
        '06_scroll', '07_scroll', '08_scroll', 'r0', 'r1', 'r2', 'r3', 'r4',
        'r5', 'r6', 'r7', 'r8', 'r9', 'r1', 'rb', 'bk', 'cur', 'hh', 'ly',
        'nav', 'nw', 'pове', 'pick', 'sp', 'sq', 'tw', 'wh', 'g0', 'm0',
        'm1', 'm2', 'm3', 'm4', 'm5', 'm6', 'm7', 'm8', 'clp', 'page',
        'car', 'end', 'tail', 'pos', 't4', 't5', 't6', 't7', 't3', 't2')


def audit(directory, alias):
    covered, noskin, junk = {}, [], []
    for f in glob.glob(f'{BASE}/{directory}/*.png'):
        base = os.path.basename(f)[:-4]
        if base.startswith(JUNK):
            junk.append(base)
            continue
        lid = alias.get(base, base)
        if lid is None:
            continue
        ok = skin_ok(f)
        covered.setdefault(lid, []).append((base, ok))
    return covered, junk


def main():
    for directory, alias in (('ref_thanksgiving', REF_ALIAS),
                             ('audit_thanksgiving', {})):
        covered, junk = audit(directory, alias)
        print(f'### {directory}: {len(covered)} layouts covered, '
              f'{len(junk)} nav/junk files')
        missing, bad = [], []
        for t in CAT['templates']:
            lid, cat = t['id'], t.get('category')
            if lid not in covered:
                missing.append(f'{cat}/{lid}')
            else:
                for base, ok in covered[lid]:
                    if not ok:
                        bad.append(f'{cat}/{lid} ({base})')
        print(f'MISSING ({len(missing)}):')
        for m in missing:
            print('  ', m)
        print(f'NO-SKIN ({len(bad)}):')
        for m in bad:
            print('  ', m)


if __name__ == '__main__':
    main()
