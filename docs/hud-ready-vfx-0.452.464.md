# Android review 0.452.464 — ready HUD VFX

Reference: E:/shared-handoff/dev/00112-202612090940-전투HUD_스킬완충_VFX_검수/01_개발_패치지시문.md and the attached 해동록_전투HUD_스킬완충_VFX_개발공유.zip. The supplied MP4 and colour JSON were inspected; no demo charge timings, sizes, placements or balance values were imported.

Android review APK only. Public Android stays 0.452.463, Windows stays 0.452.462. Full baseline remains 0.452.452; immutable updater/signing IDs remain untouched.

- Real fractional SP drives a central circular aperture over the authored inactive silhouette. No independent timer or countdown labels.
- One interior energy expansion ends at 0.55 seconds. Original icon size and input circles remain stationary. Dark image background receives the wave while the bright icon marks stay legible.
- Two opposed rim streams turn at 4.6 rad/s, with a thin attached aurora. Main widths 3.8 / 1.8 local pixels with 7.0-pixel low-opacity aura follow the doubled reference appearance, not a blind multiplication of the old game effect. Same shape and tempo, ten approved colours.
- General readiness lights both portrait and small circle; ultimate lights only its own large circle. Existing unlock, SP costs, skill dispatch, damage and hit regions are unchanged.
- Freeze the visual clock on pause, stop light immediately on SP consumption, incapacitation, KO or end. Reaching 3SP does not repeat 2SP expansion. Effects ignore input and use no per-frame node creation, external textures or particles.

Internal verification: hud_ready_vfx_464 (107 checks), existing actual touch/mouse memo_ui_followup (120), gahui_han_motion_integration (51), ready_circle_effect_tests (5). Updated live encounter test hud_ready_vfx_live_464 covers all five solo replays, real speed/pause, thresholds and SP remainder. Tests run in isolated profiles, at desktop-rendered cover-like / unfolded aspect ratios; these are not physical Fold results. Old skill_charge_hud_final expectations for countdown numbers and icon scaling are superseded and are not claimed passing. Existing CanvasItem/ObjectDB shutdown warnings in full-world tests remain.

Brightness, aura and device heat/performance require the user's later Fold review; no speculative brightness increase has been added. QA logs / captures: E:/RoxHistory/Scratch/Hud-Vfx-464. Official installer remains in D:/workspace/roxhistory/build only. No new handoff duplicate or public release was made for this review request.
