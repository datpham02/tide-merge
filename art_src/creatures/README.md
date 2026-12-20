# Creature sources (SVG): no longer the runtime art

Since SOU-246 (2026-12-20) the runtime creature layers in `assets/creatures/`
(`<id>_base.png`, `<id>_eyes_open.png`, `<id>_eyes_closed.png`) and the set
bases in `assets/skins/cs_*/` come from the Board-approved AI sources in
`art_src/creatures_ai/`, exported by `tools/export_creatures_ai.gd`
(eye ellipses in `art_src/creatures_ai/eyes.json`, set colours in
`art_src/creatures_ai/sets.json`). Running `tools/export_creatures.gd` on the
SVGs here would overwrite that art; do not.

The SVGs stay as the record of the hand-drawn creatures: the two bubble layers
(`<id>_bubble_back.png`, `<id>_bubble_front.png`) are still their export, the
skin recipes in `art_src/skins/cs_*/` still declare each set's base colour
against them, and `tools/check_skin.gd` still reads them.
