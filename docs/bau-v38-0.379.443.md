# Bau v38 — 0.379.443

Source: `E:/shared-handoff/design/00096-202612071858-바우_걷기평타일반스킬_v38_확정/개발_패치_지시문.txt`.
Source hashes and the deliberately limited asset import are recorded in `bau-v38-assets.json`. All 38 handoff manifest entries were verified. The three model GLBs match the existing game assets; they were not replaced. Design originals and both ultimate candidates remain untouched.

## Integration

- The current playable Bau connection is the one-on-one motion lab. Bau is not recruited into chapter one by this change. The presentation adapter exposes visual contact events without changing HP, SP, damage totals, or campaign unlocks.
- Walk uses the actual animation length, modulo sampling, named-bone blending and a common accumulated phase for gait and world travel. Route travel derives duration from distance; no filming distance is imposed on other routes.
- Basic uses the approved back-carried totem, right/left fireballs at 0.48/1.02 seconds and A sound. Contacts occur 0.075 seconds later. Base poses are restored before corrections; no accumulated spine translation, old orb duplicate, yellow connector or added final impact sound.
- General uses the approved body/totem motion and real-time native rocks and ground shader. Visual contacts are 0.62/0.90/1.18/1.86 seconds; the final contact is index 3. The new three-second WAV starts once at time zero, pitch 1. Previous tiger and temporary audio are bypassed. Dynamic world positions drive the center and local occlusion protection.
- Instances are created once and sampled by the existing clock. Cancellation, death and exit stop audio and dispose world meshes and ground nodes. Legacy ready/run/ultimate paths remain available. No ultimate candidate is selected.

## Internal verification

- `res://tests/bau_v38_integration.gd --test-ui`: 38 checks, zero failures. Covers repeated gait, actual loop length, stop continuity, variable route distance, three repetitions of both attacks, contact counts, base pose stability, interruption/death, audio properties, old ultimate preservation and cleanup.
- Existing Bau walk-to-ready transition: passes, screen foot displacement at transition approximately 0.13 px.
- Existing battle controls regression: 53 checks, zero failures.
- Existing patch-screen recovery regression: 18 checks, zero failures.
- GPU compatibility renderer: 17.9-second walk/basic/general review completed without shader or rendering errors. Inspected basic and general finisher captures. Review: `E:/RoxHistory/Renders/Bau-V38-443/Bau-v38-review.mp4`.

Android physical-device performance, subjective sound listening and live multi-target campaign combat are not verified. This change does not claim Bau campaign integration. Build and publication evidence is recorded separately in repository `build/`; no handoff copies are created without a sharing request. Compatible signed Android PCK updates retain the existing full APK and native baseline.
