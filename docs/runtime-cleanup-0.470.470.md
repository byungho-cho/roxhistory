# Runtime resource cleanup — 0.470.470

Baseline: Android 0.452.469 (`fae0fdf78655a6fb3b8111d88b71e055f015036a`). The user approved a new full-package baseline 0.470.470 after the APK shrank by approximately 190 MB; immutable transport channels stay unchanged. Windows public release remains 0.452.462.

## Result

All five approved characters keep their current model geometry, body palette, animation sampling, motion rate, effects and sound files. Bau no longer imports six full base/V3 bodies and a hidden laboratory opponent. Two approved V3 body variants retain all unique motion clips; listening is merged into the identical travel skeleton/body. Uram's four distinct visible approved variants remain, with shared resources deduplicated. Han, Saebom and Gahui use stripped skeleton/motion donors without obsolete hidden body meshes; required attachments remain. Banks are under `game/assets/runtime/combat470`, with original source mapping in SOURCE.json. Live gameplay pose samplers were renamed out of laboratory namespaces, not discarded.

Only the 1-5 parry laboratory remains. Removed inactive 1v1 UI, opponent fixtures, preview-only effects, fake HP/damage simulation, old full-montage players and the retired model comparison toggle. Real game regression tests remain development-only and excluded from exports. `patch_test` is the live signed updater, and `TrialResident` is a live village resident; both remain. Unreferenced original design sources, history, installers, saves and signing data outside the game were untouched. Live videos are all used by the title/story/codex/party/level-up screens; none were deleted by filename alone. Font licenses and asset provenance are retained.

## Validation

- Original vs compact banks: 540 geometry, skin, material and sampled bone-pose checks, zero differences. Retired full-motion test montage clips deliberately excluded.
- Original 469 vs cleaned source: all five heroes at 1X and 2X, solo 1-1, exact casts, SP, complete hit ledger and both HP results match (10 cases). Enemy HP is raised only in this external comparison fixture to keep each case running.
- Current formation scenarios: 78 checks; loading, party changes and cancellation: 49; current live HUD: 50; parry rules: 87; parry success VFX/audio: 41; actual parry entry/restart/1X/2X: 10; party/recruitment UI: 20. Final APK and signed patch validation recorded separately below.
- The old parry flow assertion expected countdown text retired by the approved aperture HUD. It now checks the actual 2X charge rate and hidden obsolete numeric labels; game behavior was not changed to satisfy that assertion.
- Old CanvasItem/ObjectDB warnings during teardown remain; they are not claimed fixed. Physical Fold timing/touch/heat was not measured. Internal validation is the authorized default.

Performance and release verification will be appended after the signed APK is built. Local detailed logs and deletion SHA inventory: `D:/workspace/roxhistory/build/qa-clean470`.
