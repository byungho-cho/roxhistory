# Windows cumulative patch 0.470.482

Requested on 2026-12-11 (Asia/Seoul): update Windows to the current Android content without producing another installer. Android remains 0.470.482; the approved full APK baseline remains 470. No gameplay changes were made for this Windows release.

## Artifact and compatibility

- Source: `79cba535ae0910769d31f3253b14d885fff5a826` (game resources identical to Android482 implementation `09d770b16a7215b9d7660769960ef6ac6bf20c6c`).
- Preserve channel `windows-patches-0.442.444`, runtime `godot-4.5.1-windows-444` and its exact pinned 444 reference. The newer full474 reference is used for compatibility comparison, not advertised as the old baseline.
- Cumulative PCK: `build/windows-channel-0.442.444/patch-482/Roxhistory_0.442.444_to_0.470.482.pck`, 76,957,636 bytes; SHA256 `e7b0338ce76aebc01c4be5652d9a27357569051ce13ae5d7f4bf5da20d746e33`.
- Delta from474: 20,674,944 bytes, approximately20.7MB. Other compatible clients receive the cumulative pack, approximately77MB.
- Existing APK/EXE assets and baseline pins are retained. No new APK/EXE and no handoff-folder copies.

## Verification and limitations

Evidence is in root `build/qa-windows482`, including screenshots, runner scripts and process exit records. Separate assertions from process shutdown results:

- Actual distributed474 EXE mounted the signed482 cache before loading the game. Eleven targeted suites produced947 assertions with zero assertion failures: mouse23, story102, replay18, parry87, device-followup52, result-followup126, result-integration170, combat195, opening136, portrait-hit20, opening-lanes18.
- Actual444 EXE also mounted482: mouse23 and first-story102 assertions passed. Its mouse fixture process exited with access violation after its successful summary; first-story exited0.
- Actual474 fixture `result_followup_480` and `combat_final_477` exited with `0xC0000005` after all assertions passed. A rendering drain did not resolve the result fixture exit. CanvasItem/ObjectDB shutdown warnings remain. These runs are **not clean process passes**, and the underlying exit fault has not been diagnosed. It was not reproduced through normal game shutdown.
- Normal game quit comparison used isolated fresh profiles and the actual game `save_and_quit_windows()` path: embedded474 and patched482 each exited0 from village, preparation and victory result (six cases). This does not prove all possible shutdown paths free of faults.
- Headless repetition of the graphical result fixture is unsuitable: it depends on `frame_post_draw`, and the dummy renderer reports blend-shape errors. That diagnostic was stopped and excluded from pass counts. The unpatched474 attempt to run the newer result fixture hit a missing-property error and is also excluded.
- Applying482 over the exact444 and474 embedded references yields the same3894 effective payloads, with zero differing, missing or extra entries. Tombstones were accounted for.
- Signed manifest verification and tamper rejection: four checks passed. Delta reconstruction from474 reproduced the exact target SHA256.
- Android's three patch catalogs and no-reinstall policy are checked unchanged during Windows publication. Public artifact/catalog digests are verified separately in `build/postpublish-verification-0.470.482-windows.json`.
- No Fold hardware, speaker listening, or thermal verification was performed for this Windows task. The obsolete Android early-replay test's two known failures are not recategorized as passing.

Content scope and existing held items remain documented in `victory-story-tutorial-0.470.482.md`. Functionality was not changed to hide a test failure or alter release maintenance behavior.

Publication re-export retained 1,608 of 1,609 patch resource payloads exactly. Only compiled `battlefield_reset/han_motion/han_motion_viewer.gdc` changed; no source changes. Final signed payload verification, delta roundtrip and fresh actual-native mouse/story checks are recorded separately under `final-*` logs. Do not describe all 947 pre-publication assertions as rerun on the final byte-identical pack.

Final published pack: actual474 native first-story102 assertions passed and exited0; mouse23 assertions passed with its fixture shutdown access violation still present. Public catalogs/digests verified; Android channels unchanged.
