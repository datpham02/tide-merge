# SOU-272: Settings without "Reset best score" (2026-12-25)

These are real game renders at 1080 x 1920 with no insets. They were made with the windowed
renderer (Vulkan, Forward Mobile) and `--audio-driver Dummy`. The Settings scene runs
alone over its own deep water, with Reduce Motion on so the rays stand still. Settings and
progress are kept in memory only. The debug ad stub asks for the privacy options and a
privacy URL is set, as in the SOU-248 renders.

The `before_*` pictures use `scripts/ui/settings/settings.gd` from `main` (26d9fc4). The
`after_*` pictures use this branch.

| Case | Picture | Controls rows | Controls plate | Inset top / bottom | Group gap above / below |
| --- | --- | --- | --- | --- | --- |
| Release, with Leaderboard | `before_release_leaderboard_1080x1920.png` | Haptics, Leaderboard, Reset best score | 569 | 24 / 24 | 147 / 146 |
| | `after_release_leaderboard_1080x1920.png` | Haptics, Leaderboard | 417 | 24 / 24 | 223 / 222 |
| Release, no Leaderboard | `before_release_no_leaderboard_1080x1920.png` | Haptics, Reset best score | 417 | 24 / 24 | 223 / 222 |
| | `after_release_no_leaderboard_1080x1920.png` | Haptics only | 265 | 24 / 24 | 299 / 298 |
| Debug, scrolled to the top | `before_debug_top_1080x1920.png` | Haptics, Leaderboard, Reset best score | 569 | 24 / 24 | full panel |
| | `after_debug_top_1080x1920.png` | Haptics, Leaderboard | 417 | 24 / 24 | full panel |

"Group gap" is the space from S_top to the top of the title box, and from the bottom of
Back to S_bot. The 1 px difference comes from rounding half of an odd number. In every
`after_*` picture, no button reads "Reset best score".

The renders come from a local script that was not committed (it is outside the write
set). It works like `tools/render_phase4.gd` `_render_settings`, with three cases: a
`LeaderboardServiceStub` (row shown) or a `LeaderboardServiceNone` (row hidden), and
`debug_build` false or true with `scroll_vertical = 0`.
