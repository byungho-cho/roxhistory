# Han result animation — 0.470.485

Approved handoff: `E:/shared-handoff/design/00121-202612110553-한결_승리패배_캐주얼풍_최종확정/00_개발_패치지시문.md`. Applied only the seven `02_게임적용/han-result-*` files after checking every SHA256 against the handoff manifest. These are supplied packed-alpha videos and RGBA stills, not new runtime3D models or newly generated artwork. Original generation/review material stays in design; no shared-handoff copies made.

- Victory: approved tumble → landing → weapon-up cheer. Defeat: corrected approved stoneblade throw → sit. Both97frames/24fps, approximately4.0417s, unretimed. Physical1920×540 uses left960×540 colour/right960×540 alpha. Existing horizontal mask retained; logical display960×540, standing body300px and foot(480,418), same result actor rectangle/transform as484.
- New start/end PNGs use their own RGBA. Removed the old blue chroma-key from this screen so the blue handle jewel is preserved. No changes to the separate level-up packing shader or assets.
- End selected by actual stream `finished`, observed4.125s at24fps in capture. Initial skip window follows97/24 instead of old victory5/defeat3; UI/star/reward/audio clocks unchanged. Removed the old six-second glint restart; the new end is held without additional decoding. Supplied no-glow compatibility hold replaces the old file, but is not loaded by this path.
- Existing SVG titles/brushes, reward calculation/actions, first-story suppression, lighting/smoke, fireworks/sounds, other heroes, town/combat motion and level-up are unchanged. No dedicated landing/weapon sound added or paid generation used. Existing sound files and UI cue times retained; physical speaker synchronization is not verified.

## Verification

Root `build/qa-han-result485` contains actual game result captures and `Han-Victory-Actual-Game-485.mp4` / `Han-Defeat-Actual-Game-485.mp4`,8.375s each at1280×720. Captured through the real result/reward factory using controlled outcomes, not a claim to have played an entire battle. MovieWriter24fps recorded slower than wall-clock on the PC; recordings show game-time playback, not device performance measurements.

- Success24/24 and defeat25/25 assertions: actual action reaches beyond3s, stream completes near97/24; approved end at4.4/6.3/8.3s with no old hold clip; real touch skip; reduced motion at1280×966; background pause/resume; reentry; native PNG alpha; logical aspect/foot; existing SVG/CTA/first-story policy and real reward unchanged.
- Existing result/selection regression80/80: first/repeat reward+20 once, real button navigation, existing SVG axes/buttons/spacing, centered field information/last selection and first1..4 defeat shortcut suppression.
- All three Theora streams fully decoded with FFmpeg; four PNGs and seven file hashes checked. Actual contact sheets inspected: tumble/arms/weapon inside frame, throw/release/floor weapon and sit, normal standing scale/foot, no green/black rectangles or mask image exposed, no title/button overlap, new end persists beyond6s. Approved images were not repainted or rescaled frame-by-frame.
- Existing ObjectDB/CanvasItem shutdown warnings remain. No Fold physical decoding/memory/heat/frame-rate verification performed under the user's internal-validation default. Separate final patch/signature/delta evidence is recorded after distribution.

Android patch-only follows the user's standing internal-check release policy; Windows remains484 unless separately requested. Full baselines and immutable signing channels remain unchanged. No APK/EXE rebuild.
