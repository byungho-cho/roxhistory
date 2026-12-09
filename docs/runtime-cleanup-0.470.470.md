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

Local detailed logs and deletion SHA inventory: `D:/workspace/roxhistory/build/qa-clean470`.

## Final signed APK and publication

- Released Android **0.470.470**, new full-package baseline **470**; Android versionCode 471. Same distribution signer; overwrite installation retains the existing save namespace. No uninstall is needed. Existing compatible PCK users are not forced to download a full APK. To reclaim bytes embedded in an older APK, install this new full APK over it.
- APK: [Roxhistory_0.470.470.apk](https://github.com/byungho-cho/roxhistory/releases/download/v0.470.470/Roxhistory_0.470.470.apk), 879,441,628 bytes, SHA256 `8e1e1906609815aa930af019415371d8e98abf0297dfeae8da4ca65586da3b2b`.
- Previous 469 APK 1,069,597,410 bytes → new 879,441,628 bytes; **190,155,782 bytes / 17.8% smaller**. Removed 268 tracked inactive files (346,058,291 bytes) and added 8,547,085 bytes of lossless resource banks, besides source restructuring. Disposal of untracked generator prototypes is separately inventoried and not counted as original source savings.
- Final APK: all 10 exact gameplay traces match the 469 baseline; 49 real loading/party/cancel checks and 10 actual parry flow checks pass without missing resources/script errors. Original native 436 reference + cumulative 470 PCK also passes the 49 route/party checks.
- All three signed compatibility channels (436/433/379) promoted the **already tested** artifacts. The promotion helper reuses the official publisher's publication section and verifies clean source, tested manifest/signature hashes, published predecessors, cumulative bytes and delta bytes before uploads. No second export replaced the tested files.
- Public APK/PCK/delta metadata digests and source tag verified; downloaded public catalogs: 16 signature/tamper/policy/Windows invariant checks pass. All 3 delta reconstructions exactly match their cumulative pack hashes. Windows remains 0.452.462. Source tag commit `d3fbd09c2afe233130bf819480069aa9e1f9fe5b`.
- Exact signed APK native reference retained in `build/full-baseline-0.470.470/reference`; old immutable references, rollback packs, installers, releases and signing are preserved. The future public version format is `0.470.<patch>`; compatibility transport names are unchanged.

## Measured loading comparison

Three alternating fresh desktop processes per version using their exact signed APK resource payloads. Same PC, same three-person replay party, immediate skip/click, background warming suppressed for this cold comparison. **Not Fold or Android physical-device timings.**

- Cold first hunt: 469 trials 4.308 / 3.823 / 4.012s, median **4.012s**; 470 trials 2.761 / 2.453 / 2.490s, median **2.490s** (**37.9% faster**).
- After village background preparation: **0.265s**; village roundtrip: **0.165s**. Scene construction itself ~0.271s before and after.

Sequential character resource attribution, three varied-order runs per version, medians:

| Bundle | 469 | 470 |
|---|---:|---:|
| 한결 | 1.448초 | 1.446초 |
| 우람 | 1.754초 | 0.829초 |
| 새봄 | 0.448초 | 0.233초 |
| 가희 | 1.428초 | 0.604초 |
| 바우 | 2.261초 | 0.298초 |
| 꽃사슴 | 0.311초 | 0.315초 |
| 공통 전장/UI | 1.068초 | 1.070초 |

These attribution values include shared resource caching and are not additive player-visible wait times. Han's attributable bundle is effectively unchanged; the large improvements are in Uram, Saebom, Gahui and especially Bau. All 24 actively referenced shipped video payloads remain byte-identical; no actual audio/video payload was removed. Unused catalogs, UI prototypes, hidden opponent assets and superseded model donor geometry were removed only after tracing dependencies.

## Required version-470 D: cleanup

Cleanup ran once after public release and update verification. Only obsolete imported data, generated Gradle intermediates and hash-verified QA payload/reconstruction duplicates were removed. Installer files were explicitly excluded.

- D: free before **124,446,973,952** bytes; after **129,305,726,976** bytes; **4,858,753,024 bytes (4.86 GB) recovered**, 8,041 temporary files removed.

Detailed record: `build/cleanup-d-0.470.470.json`. Active work, asset originals, source history, backups, saves, signing, current full baseline, patch chains/rollback and published APK/EXE assets remain. Physical Fold touch/heat testing was not performed; user-approved internal verification was used.
