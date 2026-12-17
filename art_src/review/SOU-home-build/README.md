# SOU-228 review evidence: the built Home screen

`tools/render_home.gd` draws the real Home scene (`scenes/ui/ui/ui.tscn` with its
`MainMenu`) into this folder. It needs a renderer, and the permission layer does not let
`gameplay-programmer` run `--script` on a tool, so **the Board renders them**:

```
godot --path . --script res://tools/render_home.gd
```

Run it from the repository root, without `--headless`. Each frame is drawn in a
SubViewport of exactly its size (1 px = 1 base px), so the desktop's screen size does not
matter. Both saves live in memory only. Their paths point into
`user://render_home_memory/`, a folder the tool never creates, so it cannot write over
the real `user://` files. The tool prints the files it wrote and exits with code 1 on any
failure.

| File | Shows |
| --- | --- |
| `home_<W>x<H>_noinsets_mid.png`, `home_<W>x<H>_insets_mid.png` | 1080 x 1920, 1080 x 2400, 1080 x 2640, 1440 x 1920, without insets and with T 120 / B 60. Mid-progress save: 2 450 coins, best 581, level 17, 48 stars, one unseen Ocean Book entry (Book badge on) |
| `home_<W>x<H>_noinsets_new.png`, `home_<W>x<H>_insets_new.png` | the same sizes for a new player: 0 coins, best 0, no stars, no badge |
| `home_1080x1920_extremes_other_set_all_badges.png` | H31: the Candy Shore creature set, all four badges, a best of 999 999 999 and a balance of 9 999 999 |
| `home_1080x1920_creature_boxes.png` | H11: each creature's part 0.4 box outlined in white and its visible body in gold |

The creatures are frozen at t = 0.6 s for every still. Play's breath, the logo float and
the rays keep running, so those three can differ slightly from frame to frame.
