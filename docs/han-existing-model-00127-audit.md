Follow-up: Android0.470.497 corrects the delayed trajectory/radius issue after explicit user authorization; see han-construction-0.470.497.md. The observations below describe the earlier496 audit and are preserved as history.

# 00127 existing-model priority audit — 2026-12-12

Instruction: `E:/shared-handoff/design/00127-202612120646-한결_평타v6_1차패치_인계/04_기존모델_우선적용_추가지시.md`.

## Outcome

The requested existing approved V3 model, 00125 body palette and 00127 v6 option-2 basic implementation are already connected in public Android **0.470.496**. The basic was published in 0.470.495. No model or gameplay replacement was necessary for this audit; no product-code changes, package export, version increment or publication were made. Windows remains 0.470.494. No shared-handoff copy was created.

This is a runtime/resource verification, **not complete visual-parity approval**. The enlarged basic recording shows a broad upper mist segment that appears separated from the current bright line during part of the second sweep. Its source is the existing delayed volume layer, not an additional character model. The 0.23-second delay also means the current bright line and delayed mist need not coincide in a still frame. A defect and its exact cause have not been established; do not claim the appearance matches the supplied reference completely. External process-order and time-normalization experiments did not establish a complete correction and were not adopted.

## Actual runtime bindings

- Visible scene and adapter preload: `res://design_han_v3/Han-V3-LOD-10000.glb`; 24-bone rig.
- Skinned body shader: `res://scripts/combat_retouch_00125/han.gdshader` through `design_han_v3/style.gd`.
- Existing approved stoneblade: `res://battlefield_reset/han_motion/han-approved-stoneblade.glb`. Its original materials are retained; the body palette is not applied to weapon meshes.
- Basic: `res://scripts/han_basic_v6/effects.gd`, `mode=2`, `delay_fx=0.23`, forward/reverse sweeps and second-cut mapping present.
- Legacy donor meshes are hidden. No 00128 Meshy/12k model, new skeleton or v7+ trial motion was introduced.
- Existing general skill, ultimate/blue spirit, SP rules, damage event and approved audio connections remain unchanged.

Checks mounted the actual native reference plus published cumulative 0.470.496 PCK. For each immutable Android 436/433/379 transport, the 22 scoped model/weapon/palette/basic/deer resource hashes are identical between published 495 and 496. Public primary latest.json SHA-256 matched the local published catalog: `522c2f865afadb4c572e77bc844935550afe96cec178e58276b023ab4a909dd9`.

## Verification and evidence

Evidence root: `D:/workspace/roxhistory/build/qa-han-existing-00127`.

- `final1x.log`: 71 checks, 0 failures, exit 0.
- `final2x.log`: 71 checks, 0 failures, exit 0.
- `movie.log`: 63 checks, 0 failures, exit 0. Preparation, approach/idle, repeated basic, manual general, manual ultimate and return were recorded in the actual game screen with a private QA profile.
- `published-payload-evidence.json`: per-channel resource hashes.
- `Han-Existing-V3-00127-FullSet.mp4`: 1280×720, 30 fps, approximately 25.63 seconds.
- `Han-Existing-V3-00127-Basic-Zoom.mp4`: enlarged basic excerpt; the visual limitation above is visible here.
- `1x/layers-all.png`, `layers-no-volume.png`, `layers-only-ground.png`: isolated draw-layer diagnostics. Removing the volume removes the broad upper segment; this alone does not prove a rendering fault.

The early `review1x` test incorrectly classified weapon effect meshes as skinned body meshes and failed one shader-binding assertion. Only the external test filter was corrected; the final tests inspect skinned body meshes. Preserve that rejected log. Diagnostic/prototype runs deliberately stop before the full-suite summary and must not be counted as passing gameplay suites.

All capture/test drivers, fixed-endurance QA targets and experiments stayed outside the product source under build/. Internal inspection does not verify Fold touch, physical sound playback, heat or device performance. Dummy audio was used for recording; cue/event checks do not establish acoustic parity. Existing approved hand/shoulder structural limitations and CanvasItem/ObjectDB shutdown warnings remain. The supplied v6 reference should be compared at matching phase/camera before approving any further VFX geometry change.
