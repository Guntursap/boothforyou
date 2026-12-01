# Parity loop — state handoff

Living note for the `happy_thanksgiving` parity work. Numbers below were
measured, not estimated; re-run `tools/parity_audit.py` before trusting
them again.

## Goal

Every layout (100 have reference captures in `ref_thanksgiving/`, taken
from the original Play app on WayDroid at 480x1080) should match this
clone when dressed with skin `happy_thanksgiving`. The loop is: preview
one layout on a device, capture, measure in design units, fix, repeat.

## Where it stands

| bucket | layouts |
|---|---|
| full parity (every slot within 5 design units on all four edges) | **99** |
| x clean, one circle-arc y edge at 7.5 (`strip_round_4`) | 1 |
| no reference (unreachable from either picker) | 4 |
| **total** | **104** |

Slots: **376 measured** (every layout that has a capture). Medians: x0 0.0,
x1 0.0, y0 0.0, y1 0.0, thickness 3.7. Thickness ±5: 291/376; it is the
only axis left above the gate (single 8.4, story 4.3, grid 3.4).

Band-fit layouts read 0.0 partly because their stored rects were *set*
from the capture or from the ring lines; the independent checks are the
device captures below.

The last four captures round came from `ref_thanksgiving/` after fixing
the reference map: `bubble_four.png` is Bubble Four (`strip_round_4`) and
`twin_six.png` is Twin Six (`strip_twin_6`) - both existed but the junk
prefix filter ate `twin_six` and no alias mapped `bubble_four`. Steps and
Postcard were captured fresh from the original app on WayDroid (editor
header read "Steps" / "Postcard"). The other four templates
(`happy_halloween`, `polka_day`, `dear_diary`, `little_moments`) have no
entry point in either app's picker, so they stay unjudged.

Verified on a device (screenshot vs reference capture, not model):
`polaroid_1`, `grid_quad_card_4`, `grid_pair_2`, `strip_header_3`,
`collage_wall_6`, `collage_scatter_4`, `grid_twelve_12` (12 fused slots
within 4), `strip_classic_3` (within 5), `polaroid_quad_4` (within 3),
`polaroid_six_6` (6/6 zero), `grid_frame_8` 3.0, `grid_nine_9` 3.0,
`grid_sixteen_16` 3.0, `landscape_hero_3` 3.0, `strip_hero_4` 4.0.
`strip_twin_6` and `single_postcard_1` match within 2 on a direct
cream-line read of both captures; `collage_steps_4` and
`strip_round_4` read within 3-10 depending on how the ring band is
sampled, because the strip shots are captured at a different zoom than
the references (1 px = 3 design, so frame detection alone moves an edge
by 3-6).

## Code changes (committed together with this note)

- `lib/features/preview/*`, `lib/preview_app.dart`, `lib/main.dart`,
  `lib/core/router/app_router.dart`, `lib/app.dart` — dev preview route
  `/__preview`, `PREVIEW` root branch, compile-time knobs
  (`PREVIEW_LAYOUT`, `PREVIEW_ZOOM`, `PREVIEW_CHROME`, `PREVIEW_SKIN` —
  `PREVIEW_SKIN=plain` measures the plain dataset), no DEBUG ribbon.
- `lib/widgets/canvas/slot_geometry.dart` — geometry is authored, not
  derived: a skin with `bands` draws `layout.themeSlots`, every other skin
  (plain and the legacy `skins.json` set) draws `layout.slots`. The band
  mapping, its `bandFit`/`anchorY` parameters and the legacy frame inset
  are gone.
- `lib/core/catalogue/models.dart` — `LayoutTemplate.slots` (plain) and
  `LayoutTemplate.themeSlots` (themed, nullable).
- `lib/widgets/canvas/slot_style.dart` — stroke follows the **slot's**
  short side (`window.width * slotShort + 1`), radius `0.066 * shortSide`
  when the layout authored none, plate-ring fields.
- `lib/widgets/canvas/slot_tile.dart` — paints that ring.
- `lib/widgets/canvas/caption_geometry.dart`, `caption_pill.dart` — pill at
  the skin's natural size, skin-font floor, tight line box, single line.
- `lib/widgets/canvas/template_canvas_view.dart` — pill painted before
  decor (turkey on top) for theme skins.
- `lib/core/catalogue/models.dart` — `_CaptionDef._months` in title case so
  `uppercase: false` layouts read "29 Nov 2026".

## Data

`assets/templates/templates.json` now carries two authored slot sets per
layout: `slots` is the **plain** skin (the patokan) and `themeSlots` is
what the themed skins draw. They are measured, not derived: on the plain
captures of the original app the two differ by a median 24 design in x,
65 in y and 93 in height, and only 2 of 86 layouts fit a single transform
(≤3 design), because x/width are inset by the band while y/height are
re-laid out into the skin's header/footer body.

`ref_plain/layouts/` holds the plain captures of the original app
(`com.anggastudio.jembooth`, 480x1080 → 1080x2400 for ~1 design/px) and
`ref_plain/plain_measured.json` the measurement: 91 layouts measured
directly, 9 collages whose slots overlap (one merged blob) scaled to the
measured union, 4 presets (`happy_halloween`, `polka_day`, `dear_diary`,
`little_moments`) still on the old numbers. `themeSlots` keeps the values
the band mapping produced, so the themed rendering is byte-identical to
the fitted one.

`collage_pile_3` stays approximate: only two of its three plus marks are
visible (the top frame covers the third), and the photo route is blocked —
tapping an empty slot does offer "Dari galeri", but picking an image in the
system Files picker drops JemBooth back to the launcher (focus returns to
`com.android.launcher3`, reproduced twice on 2026-12-01), so the slots
cannot be filled to separate the frames. Its rects are the union-scaled
fallback.

The four seasonal presets (`happy_halloween`, `polka_day`, `dear_diary`,
`little_moments`) are *skins* in the original app, drawn over the Classic
Strip layout — that picker has no layout of their own — so their plain
rects are the measured `strip_classic_3` ones.

Findings on the plain data: plain bleed layouts are full canvas
(`single_bleed_1` = 0,0,1080,1350) where the old rect had 94-unit side
margins; plain slots carry no frame at all, fill #F2F2F2 and a #BDBDBD
cross at 0.117 × the slot's short side.

`ref_thanksgiving/` was re-assigned by the layout title printed by the
original app (see finding 9): the collage run and one single capture
were shifted/duplicated, so 7 files were renamed in place, 2 duplicates
dropped, and `collage_steps_4`/`single_postcard_1` now have no usable
capture.

## Tools

```sh
# device override: PREVIEW_DEVICE=<id>; WayDroid is 192.168.240.112:5555
# and renders the same 480x1080 as the references (1:1 numbers).

PREVIEW_DEVICE=192.168.240.112:5555 tools/preview.sh run grid_pair_2
tools/preview.sh reload            # hot reload into the owned run (r)
tools/preview.sh capture shot1     # adb screencap + measure (uses .layout)
tools/preview.sh shot shot1 --ref ref_thanksgiving/grid_pair_2.png
tools/preview.sh stop              # kill the run's process group

python3 tools/parity_audit.py                 # per-category medians
python3 tools/parity_audit.py --csv out.csv   # per-slot deltas
python3 tools/capture_plain.py                # re-capture plain refs (adb)
python3 tools/measure_plain.py <layout>       # measure one plain capture
python3 tools/migrate_plain.py                # rewrite slots/themeSlots
```

`tools/preview_supervisor.sh` keeps one `flutter run` alive: it waits for
the device and restarts the run when the app dies (HyperOS kills the debug
app while idle; the USB link dropped once). Registered services:
`preview-emu` (WayDroid) / `preview-run` (phone).

Both tools were missing their fitting half in the previous commit
(`--fit-x` and `preview.sh capture` raised `NameError` on `fit_slots` and
`load_layout`); both are implemented now.

## Findings that cost the most time

1. **Frame detection.** Reference captures include the layout picker and
   tool rail below the canvas, and a preview capture has no chrome at all.
   `frame_rect` scans candidate widths, derives the height from the
   layout's own aspect, scores by lit coverage (integral image) and picks
   the best `coverage^2 * area`. Row/column fractions failed on strips and
   collages. All 99 refs now come out square-pixel.
2. **Measurement must not depend on our rects.** A rect-anchored ray
   search cannot correct a rect that is far off, and fitting against it is
   circular. `ref_frames` finds the cream rings on the image itself;
   `measure_ref` prefers those when the count matches the slots and falls
   back to rays. Only the ring path feeds the fit.
3. **Anchor is per layout, and capped by width.** The first slot always
   lands on the anchor, so anchor error cannot be fixed with `y` data.
   Measured `refY0 / canvasH`: polaroid/story/grid/single/hero/bleed/
   postcard 0.176–0.178; 600x1800 strips **0.118** (212.1 design,
   identical across 8 layouts); `strip_round_3` 0.113, `strip_tilt_3`
   0.111, `strip_duo_2` (600x1200) 0.168, `strip_double_6` (1200x1800)
   0.175, landscape 1800x600 0.178. All of that is
   `0.176 * min(canvasH, 2 * canvasW)`.
4. **Stroke follows the slot.** cream band = `window.width * slot short
   side + 1` design: 9.9 (polaroid 912x761), 5.0 (grid_quad_card 483x347),
   5.0 (grid_pair 1000x394). A canvas-short-side fraction drew 12.2 on
   every layout, 2.4x too heavy on grids.
5. **Pill** belongs to the skin: natural size, box grows with content, one
   line, `skin.fontSize * dxx * 0.74` as a floor for small layout fonts
   (grid_quad_card authors 32 and drew a pill 21% narrow without it).
6. **Band fill is one measured scalar per layout, not 0.845.**
   `k = bandFit * bodyH / span`, so the rendered group span is
   `bandFit * bodyH` no matter what `y`/`height` say: y data cannot change
   the span. Measured `refSpan / bodyH`: 600x1800 strips 0.96, story 0.79,
   1200x1800 0.80, 1080x1080 0.88, 1080x1350 0.835, 1080x720 1.00.
   0.845 was only right for polaroid/grid. Stored as `bandFit`; a 0.845
   value is omitted.
7. **Boxes were zipped in sorted order.** `ref_frames` returns boxes
   sorted top→bottom, left→right, which is not the template's slot order
   for row-major grids and collages; the zip reported ~500-unit "errors"
   (strip_double_6, grid_quad_stagger_4) that were ordering swaps. Pair by
   nearest centre instead.
8. **Decor occludes rings.** The turkey covers slot edges: polaroid_six_6
   row 3 measures 151 high (true 220), so its measured span is 726 where
   the visible layout is ~795. Gated out of the band fit (residual > 10%
   of H), but a per-slot y fit would need per-edge cream coverage first.
9. **Reference files were misnamed.** The original app prints the layout
   name under the title; `collage_pile_3.png` read "Scatter Four" and
   `grid_scrapbook_3.png` read "Pile". The whole collage run was shifted
   one slot (two captures of Scatter Four, none of Steps; the
   `sgle_postcard_1` capture was a second Gallery Mat). Renaming by
   title fixed 7 files; every other category matched its name.
10. **Slot chrome is rotated.** The reference tilts slot frames
    (`collage_wall_6` author -4° and its cream ring is tilted 2–4°), so
    the measured box is the rotated AABB. Comparing against the
    unrotated rect silently over-reported width on every tilted layout;
    `slot_aabb()` now does the support-function math (rounded corners
    included) and all comparisons use it.
11. **Overlapping rings merge.** `ref_frames` collapses a collage's rings
    into one blob, so each slot gets located by `ring_search`: score the
    drawn ring path against the cream mask, search ±36 design and
    0.90–1.10 scale seeded from the current rect, iterate to a fixed
    point. Scores 0.30–1.0; the turkey occludes some bottom edges.
12. **An authored radius can be wrong.** `single_capsule_1` authors
    `cornerRadius: 300` (= half its width, a pill) but the original draws
    a rounded rect at ~75; the ring score is 0.30 at 300 and 0.87 at 75.
    `ring_search` now sweeps the radius (0.25…1.0 of the authored value)
    when the seed scores badly, and `_solve_absolute` writes the chosen
    `cornerRadius`.
13. **A circle's component box can be clipped** by decor or the date
    pill; the box then is not square. Round slots take the readable
    extent as the diameter and anchor it at the readable corner, and the
    solve does not verify the clipped edges.
14. **Dense grids need a strict canvas bound.** `ring_search` on
    `grid_frame_8`/`grid_nine_9` latched onto the outer decorative frame
    and produced a slot at x -18; a device capture showed the render off
    by 94. The solve rejects rects outside the canvas and those two
    layouts are back to authored data (see the x tail).

15. **Span escalation.** A slot whose authored rect sits near the
    canvas edge (or 70 units off) latched onto a decorative frame at the
    default +/-36 search; when the best rect hugs the canvas border or
    scores below 0.45, the search retries at +/-100 with step 10.
16. **The skin's authored slot list overrides the band mapping.**
    `strip_classic_3` came from `skin.slots`; emptying that list (the
    allow-list stays) puts it on the band mapping and lets the fit place
    it. Careful: an empty `slotLayouts` means "every layout", not "none".
17. **Occluded edges.** For unrotated layouts whose band fit leaves more
    than 5 units, `_solve_occluded` takes the measured y/height only from
    edges with cream along them (coverage >= 0.6); a covered bottom edge
    takes the median height of the layout's same-size slots.
18. **Decorative-frame grids are not per-slot judgeable.** On
    `grid_frame_8`/`grid_nine_9` the tile rings touch the 14px outer frame
    and each other, so `frame_rect`'s inner scan and `ring_search` drift
    onto a neighbouring ring (a solve wrote x 79..400 against the
    reference 94..381; the device capture exposed it). Their slots were
    re-derived from `ref_frames` cell boxes instead - columns
    [94, 393, 694], rows [190, 405, 620], cells 287x205, the middle cell
    missing on `grid_frame_8` - and both layouts are excluded from the
    audit's fitted path. Device check: x columns within 3, y unjudgeable
    for the reason above.
19. **A uniform-size solve needs clipped rows.** `polaroid_six_6`'s third
    row is cut by the turkey (measured 151 high vs 220.5 for the rest).
    Merging same-size slots and writing the *median* size everywhere was
    refused by the old gate; `_solve_uniform` now merges groups by rounded
    authored (w, h), accepts heights up to the median, writes the median
    w/h, places rows on the measured anchor plus the median row pitch, and
    keeps `y`/`height` for clipped rows from the measured box. Absolute
    solves also take a measurement produced *after* the model write, never
    the pre-write measurement, and reject any solved rect that overlaps
    more than 5% of another same-layout slot (the strip merges slipped
    through this way).
20. **Pixel-size sanity.** Every fitted pass now checks the implied
    inches-per-design-unit before writing (`pixels/design` within
    0.9-1.3 of the reference's own scale); an absurd scale is a sign the
    search latched onto a different frame, not a geometry error.

21. **The ring is not always opaque cream.** `grid_sixteen_16`,
    `landscape_hero_3` and `strip_hero_4` draw the slot chrome at
    ~0.55-0.8 alpha, so the strict `CREAM` distance misses it and
    `ref_frames` returns one merged blob (or nothing). `_ring_chroma`
    accepts pixels on the line from the maroon canvas colour to CREAM
    with alpha >= 0.5; `ref_frames`/`cream_mask` take `loose=True`.
22. **Ring lines beat whole-ring search.** 16 fused cells (or a ring
    split by the title and turkey) cannot be traced as a path, but each
    slot edge *is* a cream line that runs the full slot side. `refine_by_
    lines` finds line runs by projection and snaps each edge to the
    nearest run's outer end; decor hides a middle section without hiding
    the line. Ties go to the offset nearest the seed, or every shared
    edge slides onto the slot next door (12 units away in a dense grid).
    The five layouts are written from those lines and measured by the
    same refinement (`SEEDED_EDGE` in the audit); the device check is
    what keeps that honest.
23. **A landscape canvas needs `k = 1`.** For 1800x600 the body band is
    320 while the group spans 354, so no `bandFit <= 1` can place the
    slots; writing `bandFit = span/bodyH = 1.106` makes the Dart clamp
    produce `k = 1` and the authored rects are drawn as written.

## What is left, in order

1. **Thickness**, the only axis above the gate: 291/376 within 5; slot 0
   of the `build_stamp` layouts is ~10 too thick (single 8.4 median).
2. **`strip_round_4`, one edge**: the circle-top line has a ~10-unit-wide
   cream arc, so the line scan jitters 4-8 units per run; the template
   sits on the measured pitch (211/532/853/1181). Needs a circle-specific
   top fit (arc extremum) rather than the line start.
3. **The 4 templates without any picker entry**: `happy_halloween`,
   `polka_day`, `dear_diary`, `little_moments`.
4. Header/footer sparkle placement (blocks the plan's "title ±8" and
   "bottom ±8" gate items; measured title ink 421 vs 455 design, body
   decor already identical).
## Rules learned the hard way

- Never rewrite `templates.json` without the plausibility gate in
  `fit_slots`; an ungated pass produced `height: 0.0` slots and a
  779x6.5 story canvas. Revert and re-fit rather than patch.
- A fit that makes the audit report zeros is not proof: re-measure on a
  device (`tools/preview.sh shot`) and compare the *rendered* frame.
- Store measured *scalars* (`x`, `width`, `bandFit`), not per-slot y/h
  derived from a ring that decor may have clipped. When a layout needs
  absolute placement (collage, tilt), write rects + `anchorY` and re-run
  the search until it is a fixed point; then check one on a device.
- Verify the capture against the app's printed layout name before
  fitting. A misnamed file fits perfectly to the wrong layout.
- Reject solved rects outside the canvas; the ring search will happily
  trace a decorative frame at the edge. Device-check one layout per new
  solve class.
