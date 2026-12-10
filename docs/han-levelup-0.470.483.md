# Han level-up approved casual art — 0.470.483

2026-12-11, Asia/Seoul. Apply the approved handoff in `E:/shared-handoff/design/00120-202612110436-한결_레벨업_캐주얼원화_3초액션_확정/00_개발_패치지시문.md`. The user explicitly requires the existing separate scenery/character motion and all touch/slide behavior to remain.

## Change

Replace only the two Han level-up OGV files at their existing resource paths. Idle is 2 seconds/48 frames at24fps; action is3 seconds/72 timeline frames at24fps (71 decoded pictures because Theora omits a duplicate). Both are silent720×1440 RGB-over-alpha streams; logical presentation is720×720. They are already retimed; no additional speed adjustment or glow layer is applied.

- Idle SHA256: `ff7309807dd6dff93e68dbf8f18a83e940799dd4f784d7da82368bbee027f4e9`.
- Action SHA256: `60ca58271dd4f28b0960b95850e5bf1df0caecb1189f2e2e39cb891ae32b003b`.
- Keep packed-alpha shader and foreground parent. New foot anchor `(360,680)`, body-height scale `407/600` replace old canvas/anchor/scale while preserving the existing on-screen footline and407px body height at the original viewport ratio.
- Convert the old extra Han tap rectangle into the new clip coordinates so its screen-space footprint is mathematically unchanged. The common interaction area, gesture thresholds, swipe handlers, navigation, voice, feeding/growth, and background/foreground movement functions are unchanged.
- Han enters the looping approved idle; the existing touch action plays the3-second clip and resumes idle through the existing finished signal/generation guard. Other heroes retain their existing entrance actions and clips. Repeated touches retain the existing restart behavior.
- No combat/village models, other characters, sound assets, shader, backdrop or HUD layout changed. Old media is replaced in place; no source ZIPs, preview MP4s or additional obsolete clips are shipped.

Implementation source: `45810169556b6eca89f299b6a6c236d041d7f008`. Full Android baseline stays470; patch version is **0.470.483**. No new APK/EXE. Windows stays **0.470.482**. No handoff copies.

## Internal screen verification

Evidence: root `build/qa-han-levelup483`.

- Source screen:44 checks passed at1280×720 and1280×966, exit0. Exact Android436/433/379 reference+patch mounts:44 checks each passed, exit0 (132 assertions across three compatibility packs).
- Checked two idle loops without automatic action, actual touch→action, existing voice binding, action lasting beyond2 seconds and returning after3 seconds, repeated touch restart, exact old hit footprint/body height/footline, separate panorama/foreground drag speeds, canceled drag restoration, committed swipe, all five roster selections and screen reentry.
- Verified both supplied file hashes, full Theora decoding,24fps,2/3-second timelines, dimensions and transparent mask corners. Visual inspection of720/966 real-screen captures shows the mask hidden, clean framing, visible face/feet and no rectangular backing.
- `한결_레벨업_실제화면_검수.mp4` is a7.58-second fixed24fps recording of the actual game UI: two idle cycles, touch at4.17 seconds, action and idle return. It is a **silent visual review**, not a mobile performance or audio latency measurement. The raw recording used the same screen implementation, not a pasted design preview.
- Initial diagnostic per-frame PNG capture distorted real-time decoder timing and caused a timing assertion failure. Preserve those logs; the final real-time test disables that heavy capture and the separate review movie uses Godot's fixed-FPS movie writer. No gameplay timing was changed to make the test pass.
- Desktop rendering of Android ETC2 textures reports conversion-to-RGBA warnings; these are not script failures. Fold physical decoding/memory/thermal behavior and speaker listening were not verified, in line with the user's internal-validation default.

Release checks: signed catalogs/policy, exact supplied media and level-up compiled-script payloads, public artifact digests, delta reconstruction and Windows catalog invariance are recorded separately in the QA folder and `build/postpublish-verification-0.470.483.json`. Do not conflate build success with device gameplay validation.

Publication completed through all three Android compatibility channels plus the signed no-reinstall policy. Public signatures/catalogs:16 checks passed; exact delta reconstructions:3 passed. Publication re-export preserved the tested level-up compiled script, both supplied media and all other payloads except the unrelated compiled `battlefield_reset/han_motion/han_motion_viewer.gdc` in each pack. That source was unchanged; the whole pack is not claimed byte-identical. The changed-resource list is preserved in `final-payload-audit.json`.
