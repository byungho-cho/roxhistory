# S40700 and result typography — 0.470.486

Android cumulative PCK patch. Full Android baseline remains470; Windows remains0.470.484. No native installer, save migration, new ownership/recruit behavior or combat-rule change.

## Applied

- S40700 handoff: `E:/shared-handoff/dev/00124-202612110640-영웅레벨업_UI_최종인계/00_개발_지시문.md`, layout JSON and nine supplied PNGs. Figma roots5750:566/5751:22 inspected at1670×941. Reference screenshots are comparison-only. Silver panels share520px height, live growth values and68px CTA baseline. Right roster reuses five approved V3 portraits; ten approved ordinary/ultimate PNGs are reused through a lightweight art catalog without loading the combat HUD/VFX controller. Ground art follows the hero/foreground, not the fixed HUD. Bag/back/locks retain existing actions and state rules.
- Uram idle uses the supplied transparent 2D PNG; its obsolete idle decoder is no longer opened by this screen. Existing entrance/tap action, voice and finished transition are retained, returning to the new PNG. Han retains approved idle/action playback. Existing feeding costs, XP, level events, hold/tap/swipe, panorama, bag, ownership and3SP locks remain.
- Dedicated NotoSerifKR700 result font subset includes every result phrase, hero name, stage label and button character. Generated from the installed NotoSerifKR variable font at weight700, with existing OFL license. Old subset omissions caused mixed fallback weights, including defeat CTAs. Result-only font avoids altering unrelated screens.
- Result layout now measures SVG brush, stars, reward, notice and participant row bounds. Stage caption stays above the title; reward has8px after star bounds and notice10px after reward bounds. Defeat participants scale to fit above the unchanged common CTA baseline. SVG title/brush assets, actor/media, rewards, first-story shortcut policy and button actions are retained.

## Internal verification

Root distribution QA: `D:/workspace/roxhistory/build/qa-levelup486`.

- `levelup_display_486.gd`:105 assertions passed. Rendered HanLv1/UramLv5 at1670×941,1280×720 and1280×966. Actual touch feeding/costs, level event, Uram tap action→new idle, bag, carousel, five previews, fresh3SP lock, roster ownership, stone back and ink-safe bag margins checked.
- `result_spacing_486.gd`:72 assertions passed. Actual result factory rendered at1280×720,1280×966 and1445×1089; first/repeat victory and first/repeat defeat. Verified font glyph coverage, CTA fonts, title/brush clearances, stars/reward/notice gaps and three-participant row above CTAs. Controlled outcomes are UI verification, not complete battles played to completion.
- Existing combat final regression:195 assertions passed using an external fixture copy. No gameplay/SP/parry code modified. This does not claim every historical legacy test passes.
- Existing `world.restore_clear_position` physics-space warning/error occurs during village initialization/teardown; ObjectDB cleanup warnings remain. UI assertions pass; these are recorded separately rather than described as a warning-free run.

## Limits / not verified

- Physical Android/Fold, touch ergonomics on hardware, device sound and performance were not verified. Fold-shaped PC captures are layout checks only, under the user's internal-verification release policy.
- Uram action remains the existing older3D video and therefore differs in style from the new2D idle. Replacing that action requires an approved matching action asset; it was not silently removed or regenerated.
- The existing recruit button has no enabled navigation/callback in this screen. It remains inactive as instructed to preserve behavior. No new recruit screen/ownership behavior was invented.
- Gahui/Bau retain their existing preview labels and values; no missing chain damage or costs were invented.

## Published

Published Android0.470.486 cumulative PCK updates to immutable436/433/379 channels from source `84ecfb9b63a9b1e097acd957a7f6463c5a628970`, with485→486 deltas. The actual native-reference-plus-patch runs passed105 level-up and72 result assertions on each of the three channels, all six processes exiting0 through normal user quit. ETC2→RGBA fallback warnings on this Windows GPU and existing physics-space/cleanup diagnostics remain recorded; these are not physical Android performance measurements.

Public GitHub source, asset digests/sizes, signed catalogs and patch-only policy verified; runtime verification16 assertions passed, final delta reconstructions3 passed. All17 scoped exported UI/font/art payloads on each channel exactly match tested packages. Whole-pack comparison differs only in the previously documented unrelated `han_motion_viewer.gdc` exporter representation; no claim of entire-pack byte identity. Cumulative packs:43686,157,516bytes;43387,165,300bytes;379244,115,288bytes. Existing users receive the incremental patch where available; no automatic APK download or reinstall. Android full baseline470 and Windows484/full474/immutable444 channel remain unchanged.

No APK/EXE generated, no handoff copy, and no tenth-version cleanup due for486. Public verification report: root `build/postpublish-verification-0.470.486.json`; per-scope payload evidence and same-aspect Figma comparisons in `build/qa-levelup486`.

