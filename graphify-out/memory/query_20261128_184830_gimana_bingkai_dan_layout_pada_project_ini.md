---
type: "query"
date: "2026-11-28T18:48:30.981152+00:00"
question: "gimana bingkai dan layout pada project ini?"
contributor: "graphify"
outcome: "useful"
source_nodes: ["LayoutTemplate", "SkinDef", "TemplateCanvas", "SkinPainter", "SlotRect", "StickerLayer", "TemplateLayers"]
---

# Q: gimana bingkai dan layout pada project ini?

## Answer

Expanded from original query via vocab: [frame, frames, layout, canvas, slot, slots, template, layers, painter, strip, skin, rect]. Bingkai = SkinDef + SkinPainter (dekorasi kanvas: bg/pattern/plate/film; ukuran fraksi shortSide) DAN frame per-slot di TemplateCanvas (new-engine bands inset M=window+rim+outline+6; empty slot window color alpha 0.65; filled slot always cream border). Layout = LayoutTemplate (canvasW/H + SlotRect[] + layers + caption); scale=displayWidth/canvasW; stack SkinBackground→slots→TemplateLayers→StickerLayer→caption. Sticker seed=skin.id^layout.id. bingkaiSkins: plain→seasonal→rest. loadCatalogue bundled+remote merge-by-id. Export via StripExporter+ExportPreset.

## Outcome

- Signal: useful

## Source Nodes

- LayoutTemplate
- SkinDef
- TemplateCanvas
- SkinPainter
- SlotRect
- StickerLayer
- TemplateLayers