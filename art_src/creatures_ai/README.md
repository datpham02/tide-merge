# AI creature sources (Board approved 2026-12-20)

These 11 files are the source art for the creatures. They replace the
hand-written SVG creatures: the Board found the SVG line not smooth
("sao mà nét vẽ nó ko được mềm mại vây cữ kiểu cong cong méo méo"),
chose AI images ("Dùng ảnh AI tạo"), and approved this set after seeing
all 11 in the pool ("Duyệt, đưa vào game").

| File | Creature id |
|---|---|
| plankton.webp | plankton |
| shrimp.webp | shrimp |
| crab.webp | crab |
| clownfish.webp | clownfish |
| puffer.webp | puffer |
| turtle.webp | turtle |
| octopus.webp | octopus |
| dolphin.webp | dolphin |
| shark.webp | shark |
| whale.webp | whale |
| blue_whale.webp | blue_whale |

## Format

- 1024 x 1024, lossless WebP with alpha (transparent background), as the
  generator returned them; nothing was edited.
- The creature is roughly centred; the margin differs per file. Some files
  have faint, almost transparent pixels near the edges: treat alpha below
  about 0.06 as empty.
- `art_src/` has a `.gdignore`, so Godot does not import these files. A tool
  reads them with `Image.load_from_file(ProjectSettings.globalize_path(...))`.

## Provenance

- Generated with ElevenLabs (model `gpt-image-2.5-sunburst`, 1:1, high
  quality, transparent background) on 2026-12-20, each one an edit of the
  Board's chosen reference sheet `docs/design/phase4-revamp/creatures_reference.png`
  (itself generated with `gpt-image-2`). The studio's ElevenLabs account
  owns the generations.
- Each prompt asked for one creature from the sheet, redrawn alone as a
  clean game sprite: same design, pose, colours and line weight, facing
  right (crab and octopus front view), smooth navy outline, centred,
  transparent background. The blue whale prompt also asked for a slightly
  shorter, chubbier body so it fills a round bubble.
- Do not regenerate or edit these files without the Board's approval: the
  set was approved as it is.
