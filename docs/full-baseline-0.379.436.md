# Android full baseline 0.379.436

User approved startup logo concept v2, then requested a full APK and a new patch baseline.

## Startup

Native boot is black with no static logo, preventing the old small/large image jump. The actual game shows the approved 4-second one-shot sequence: black, soft appearance, centered 1× to 3× growth, sequential 해·동·록 shine, fade to black. Parameters and artwork match `E:/RoxHistory/Scratch/Startup-Logo-Concept-v2`.

The logo sits above the updater. Network checks and compatible downloads can proceed underneath it; the title video stays paused. After the sequence, show an already available update or continue the original title flow. If checking is still pending, show the existing update backdrop, without a second logo loop. App backgrounding pauses the animation. Returning to the title within the same launch does not replay it.

## Distribution

Full APK version, Android native patch base, runtime channel and APK-link label become 0.379.436. The reference PCK must be reconstructed from the exact signed APK, with every runtime payload verified, and pinned before initializing the new signed channel. Retain original signing identity and all old release/reference records.

Maintain compatible 379 and 433 channels for previous native clients. A replacement updater must retain the original native channel/cache contract, rather than adopting 436 merely because the current game pack contains that bootstrap. No automatic full APK reinstall is required. Save namespace and gameplay data are unchanged. Windows is outside this release.

## Stage information handoff

Source 0.379.435 already contains preparation-to-battle transition, initial 1SP, 2SP readiness electricity, 1-5 follow-up charge/position correction, and removal of Han's thin traveling line. Those are retained, not reimplemented. Stage 1-8 remains actual normal 3; visual reference normal 2/strong 1 must not change gameplay rank/stats. Gahui and 1-3 Uram joining are excluded.

The user subsequently supplied `전장정보_UI에셋_패치지시문_교정본.zip`. All 21 supplied SHA256 records were verified. Only its 15 separate PNG assets are imported under `assets/ui/hunt-stage-information/corrected`; instruction text, full previews, reference screenshot and Python tooling are not game textures/code. Their 1-8/1-10 assembled examples set the 625×264 outer ratio and individual card geometry. Silver/gold hollow rims, header/count chips, corner rank tags, stage stone, parry plate/sword, and the four distinct RES-056 species portraits are composed separately. Dynamic text uses existing NotoSerifKR Bold and NotoSansKR Bold for LV. The measured alpha crops and the reference's lower/right edge feather keep source image proportions.

Stage 1-8's reference strong chip is intentionally not copied: actual encounter grade remains normal 3, and the normal juvenile retains its independent gold parry rim/chip without a strong tag. Display-only species order follows the example (stag, forest deer, juvenile); real enemy formation/order/stat tables are unchanged. The shell stays opaque and number/count/cards swap atomically. Normal/strong cards share size, boss follows the supplied 300×250 source example, and parry chip spacing is exactly 13 design pixels for both.

The prior local candidate `30edcc1e` and its baseline evidence remain preserved, but were never published. Final baseline evidence must be reconstructed afresh from the corrected signed APK; never reuse that prior candidate pin.

## Verification

Real main-scene GPU capture confirms black first frame, appearance/growth/fade, and return to the title video. Tests check overlay ordering, background pause, zero-size layout safety, no replay on title re-entry, and actual stage 1-8 normal 3. The corrected information/UI regression has 87 checks, 0 failures. Real stage-selection captures at 1280×966 and 1560×720 cover 1-8/1-10 and rapid last-selection retention, using isolated unlocked QA profiles. Physical Fold is not connected; these desktop ratios are not physical Android verification. Final build/native baseline/channel checks belong in `build/qa-0.379.436.json` and deployment record.
