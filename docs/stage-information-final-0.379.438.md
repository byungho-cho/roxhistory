# Stage information final retouch — behavior included, artwork pending

Base: published 0.379.437 (`bf8aae12edee81c19b8e7d5f0e0ac7d3d0a87983`). Working branch: `codex/stage-information-final-438`. The independently verified entry/selection behavior is included in 438 with the launch fixes; final artwork remains blocked on the two source ZIPs. Do not describe this as the completed visual retouch.

Implemented independently of the missing artwork:

- Start a single 0.5-second countdown when the preparation footer first appears. Entrance completion does not restart it. Skipping and reduced motion use the same automatic information entry.
- Slide the fixed 625×264 box from the right over 0.24 seconds. Its right edge is 1634 in the existing 1672×941 design space, matching the Rules button. Existing global 48px top/bottom spacing stays unchanged.
- After first entry, retain the shell and its position; replace header data together and animate only the new cards for 0.20 seconds. Kill the previous transition on another selection. Stone state changes immediately with the existing short selection pulse.
- Pending selection supersedes the initial selection. Leaving the screen destroys its countdown and tween. Existing locked-stone shake/warning and the bottom buttons remain unchanged.

Verification: `game/tests/stage_information_final.gd` passes 29 checks; `game/tests/battle_followup_434.gd` passes 87 checks. First-play regression expectations now describe automatic entry; the complete first-play follow-up passes 33 checks, including reward and restart persistence. Latest logs are in `E:/RoxHistory/Scratch/Launch-Diagnosis-438`. These are PC checks, not physical Fold verification. ADB reports no connected device.

Remaining required inputs: `전장정보_초상화4종_및_UI교정.zip` (UI/title/panel) and `전장정보_초상화4종_얼굴중심_최종.zip` (four portraits only). Neither is present in the inspected shared handoff/attachment locations or returned by the connected Drive search. An asynchronous request for their links/local paths is pending. Current artwork and portrait crop logic are intentionally still the published versions; this work is not visually complete and must not be released as final.

Design references inspected: Figma `5154:744`, `5303:1017`; session `1fe64a0a-61a4-4f94-a631-0192019f3e28`. Those screens use flattened example panels, which must never be imported as game UI. When the ZIPs arrive, use separate original title/panel/chip assets and the final face PNGs across the whole card, preserve aspect ratio, opaque name strip and LV placement. Apply 80% opacity only to the panel's black interior. Preserve actual 1-8 normal3 data, grade/parry independence and the approved 13px chip gap.

Before completion: remove the obsolete portrait atlas crop/shader fitting; verify 1/8/10 cover and unfolded geometry, initial/skip/rapid selection captures, all new artwork identities and PNG alpha, Android APK build and applicable signing/compatibility checks. Record physical Fold limitations separately. Never change battle data, lower buttons or global margins for this retouch.
