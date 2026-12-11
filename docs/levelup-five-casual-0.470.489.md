# Five-hero casual level-up motion — 0.470.489

Approved source: `E:/shared-handoff/design/00122-202612111008-레벨업5인_캐주얼모션_장비빛_최종확정/00_개발_패치지시문.md`. Ten silent24fps OGVs and ten RGBA start stills copied byte-exact against `SHA256SUMS.txt` into `assets/ui/hero-level-up/casual-00122`. Total56,656,623bytes. The optional ten end stills, MP4 reviews and large work originals remain in the handoff; no unused duplicate post-touch movie or new generated media imported.

## Playback and framing

- Existing vertical packed-alpha shader retained: physical960×1920, logical960×960, topRGB/bottomRalpha, no chroma key. All five use source foot480,880 and reference body600. Fixed displayed body512 design pixels retains approved Han scale, with common existing Han destination foot. Removed old720/448/1112 individual canvas corrections and Uram static-image override.
- Approved idle/action pairs only; Uram now loops the supplied4s idle, and Gahui/Bau never return to old post-touch movies. Actual `finished` signal returns to current idle, with existing generation guard and immediate tap/restart. No old action-duration timer added. Existing automatic entry action, voices, pauses, growth costs/rewards and gestures retained.
- Native-RGBA start stills bridge initial decode, while decoded packed frames bridge stream changes with the correct material. Equipment glow and Gahui droplets are baked in the supplied media; no second equipment light or extra action VFX added.
- Han's exact screen tap footprint translated by the padding delta120,200; new transparent canvas margins are not hero tap targets. Background/foreground parallax and UI anchors retained. Existing growth celebration head offset now follows the common fixed body reference.
- Party picker shares the same clip table, so its five consumers were migrated too. Fixed430px reference body/unchanged destination foot503,678 fits Bau's overhead envelope below its header and Gahui droplets before the roster, without frame-dependent resizing. Its initial idle, row/tap action, voice and selection policy remain. This avoids silently replaying old Uram/Gahui/Bau media from the shared consumer.
- Battle/town models and timing, victory/defeat videos, portrait PNGs, skills/SP and ownership remain unchanged.

## Verification

Root `D:/workspace/roxhistory/build/qa-levelup489`: source hash list, clip mapping, supplied all-frame alpha-bound extrema, actual level-up/picker captures and actual-game recording. `levelup_casual_489.gd`166 assertions passed at1280×720 and1280×966, exit0. All five entry actions, actual decode960×1920, natural action completion, full idle loops, native tap/repeated tap, pause/resume, single active hero decoder, cost/XP/level event, transparent-padding input, screen reentry and picker natural completion verified.

Projected the supplied all-frame alpha envelopes through actual UI transforms: complete weapons inside viewport and clear of side panels; fixed foot/scale across actions. Bau's source top80 is retained, not cropped or scaled by per-frame bounds. A source record is metadata, not an independent full-frame decoder audit; the handoff itself reports full decode checks. Actual Godot playback was independently exercised for all ten streams.

`Levelup-5-Heroes-Actual-Game-489.mp4` is56.2s actual Godot viewport, H264 at10fps resampled from timestamped frames. Silent internal review, not synthetic compositing of the designer's review MP4 and not device performance/audio verification. Encoding tool comes from pinned official Cisco OpenH2642.7.0 in QA only; no encoder binary is included in the game.

Existing village physics-space initialization and renderer/ObjectDB shutdown diagnostics remain recorded separately. Physical Android/Fold decode performance, memory and audio are not verified. Old tests asserting Uram static idle or old720px canvas are superseded by this approved media spec, not described as passing. Android full baseline470 and Windows484 remain unchanged; no new native installer required by these media changes. Final regression, packed verification and publication will be appended.
