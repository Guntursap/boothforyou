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
| full parity (every slot within 5 design units on all four edges) | **1** (`polaroid_1`) |
| x ≤ 5, y pending | 28 |
| all slots measured, x still > 5 | 40 |
| not judgeable yet (some slot unmeasurable) | 29 |
| **total with a reference** | **98** |

Slots: **258 of 366 measurable**. Medians: x0 3.1, x1 3.2, thickness 4.3
(design units). Thickness passes ±5 for 225/233 measured slots.

Verified on a device (screenshot, not model): `polaroid_1`,
`grid_quad_card_4`, `grid_pair_2`.

## Code changes (committed together with this note)

- `lib/features/preview/*`, `lib/preview_app.dart`, `lib/main.dart`,
  `lib/core/router/app_router.dart`, `lib/app.dart` — dev preview route
  `/__preview`, `PREVIEW` root branch, compile-time knobs
  (`PREVIEW_LAYOUT`, `PREVIEW_ZOOM`, `PREVIEW_CHROME`), no DEBUG ribbon.
- `lib/widgets/canvas/slot_geometry.dart` — band fit `0.845 * bodyH / span`
  anchored at `0.176 * canvasH`, frame-stack inset removed (the frame is
  drawn inside the mapped rect).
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

`assets/templates/templates.json`: `slots[].x` and `slots[].width` were
fitted from the reference captures for **56 layouts** (272 changed lines,
`y`/`height` untouched — see the warning below). To undo, `git checkout`
the file; nothing else depends on it.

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
python3 tools/parity_audit.py --fit-x         # fit x/width (gated, safe)
python3 tools/parity_audit.py --fit-x --fit-dry
```

`tools/preview_supervisor.sh` keeps one `flutter run` alive: it waits for
the device and restarts the run when the app dies (HyperOS kills the debug
app while idle; the USB link dropped once). Registered services:
`preview-emu` (WayDroid) / `preview-run` (phone).

## Findings that cost the most time

1. **Frame detection.** Reference captures include the layout picker and
   tool rail below the canvas, and a preview capture has no chrome at all.
   `frame_rect` scans candidate widths, derives the height from the
   layout's own aspect, scores by lit coverage (integral image) and picks
   the best `coverage^2 * area`. Row/column fractions failed on strips and
   collages. All 99 refs now come out square-pixel.
2. **Measurement must not depend on our rects.** A rect-anchored ray
   search cannot correct a rect that is far off, and fitting against it is
   circular (a y fit looked perfect and changed nothing: the sampler
   followed the rects). `ref_frames` finds the cream rings on the image
   itself; `measure_ref` prefers those when the count matches the slots and
   falls back to rays. That is what raised coverage to 258/366.
3. **Anchor is per layout, not global.** The first slot always lands on the
   anchor, so anchor error cannot be fixed with `y` data. Measured
   `refY0 / canvasH`: polaroid/story/grid/single/hero/bleed/postcard
   0.176–0.178 (model is right); strip 600x1800 **0.118** (212.1 design,
   identical across 8 layouts); `strip_round_3` 0.113, `strip_tilt_3` 0.111,
   `strip_duo_2` (600x1200) 0.168, `strip_double_6` 0.175.
4. **Stroke follows the slot.** cream band = `window.width * slot short
   side + 1` design: 9.9 (polaroid 912x761), 5.0 (grid_quad_card 483x347),
   5.0 (grid_pair 1000x394). A canvas-short-side fraction drew 12.2 on
   every layout, 2.4x too heavy on grids.
5. **Pill** belongs to the skin: natural size, box grows with content, one
   line, `skin.fontSize * dxx * 0.74` as a floor for small layout fonts
   (grid_quad_card authors 32 and drew a pill 21% narrow without it).

## What is left, in order

1. **Anchor per layout.** Add an optional measured anchor (or a
   per-family rule) so strips land at 0.118 instead of 0.176. Everything
   else is already at 0.176. Until then strip y is off by ~100 design.
2. **Fit x for the 40** layouts that are fully measured but still > 5
   (median now 3.1 overall, so this is the tail).
3. **The 29 unmeasurable layouts**: collages (overlapping slots merge into
   one cream blob) and multi-column grids whose rings fuse. Needs a
   rectangle fit (splitting merged rings by cream columns) or per-slot
   seeding from the layout's column structure.
4. **Then y** for the 28 that are x-clean: after (1) the y fit should be
   re-run; it is only trustworthy now that measurement is independent.
5. Header/footer sparkle placement (blocks the plan's "title ±8" and
   "bottom ±8" gate items; measured title ink 421 vs 455 design, body
   decor already identical).

## Rules learned the hard way

- Never rewrite `templates.json` without the plausibility gate in
  `fit_slots`; an ungated pass produced `height: 0.0` slots and a
  779x6.5 story canvas. Revert and re-fit rather than patch.
- A fit that makes the audit report zeros is not proof: re-measure on a
  device (`tools/preview.sh shot`) and compare the *rendered* frame.
