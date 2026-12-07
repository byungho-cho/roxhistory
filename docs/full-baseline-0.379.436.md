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

The corrected `전장정보_UI에셋_패치지시문_교정본.zip` has not been supplied/found at the time of this preparation. Its 01 instruction and 1-8/1-10 previews must be inspected before claiming that corrected art is integrated. No complete preview is to be used as a game texture. Do not publish a combined corrected-UI claim without the ZIP.

## Verification

Real main-scene GPU capture confirms black first frame, appearance/growth/fade, and return to the title video. Tests check overlay ordering, background pause, zero-size layout safety, no replay on title re-entry, and actual stage 1-8 normal 3. Final build/native baseline/channel checks belong in `build/qa-0.379.436.json` and deployment record. Physical Fold is not connected; desktop ratios are not physical Android verification.
