# Last hunting setup and village prefetch — 0.470.471

Full APK baseline remains **0.470.470**; current Android version is **0.470.471**, native versionCode 472. Windows public release remains 0.452.462. Immutable updater transport channels are unchanged.

The last selected/entered hunting destination is committed on preparation entry, selection/preparation exit, battle exit and app pause/close. Existing party selection storage is retained. Preparation cells are now saved even when the player leaves before starting a fight; automatic entry still commits grain/counts atomically through its existing path. No live combat HP, SP, timers, targets, casts or reward snapshots are saved or resumed.

Village entry and the hunting button restore the saved stable route ID before queuing the existing asynchronous manifest. Missing, corrupt, fractional, unknown or locked IDs fall back safely to 1-1. Chapter/visual slot is derived from the catalog instead of dividing reordered Chapter 1 route IDs. Existing ownership, first-challenge party restrictions and stage unlock rules remain. Hunting reset clears the saved destination. Codex replay and the hidden parry layout probe cannot change the real destination. A rejected save leaves the current setup and last committed state intact.

This hides preparation behind time spent in the village; it does not eliminate the resource work. Resources must actually finish loading before entering the battlefield. An immediate click, a different stage/party, or OS memory pressure may still need the bounded loader. The shared Han/Uram/Saebom dependency bundle is unchanged in this patch. Scene construction on the main thread remains, so 0.1s is not guaranteed.

Internal source verification: 30 actual setup/save/reload/placement/abandoned battle/corrupt ID/reset/failure cases, 49 preparation/party/cancel routes, 10 background-cache cases, 10 parry flow cases pass. Five characters × 1X/2X produce exactly the same casts, SP, complete hit ledger and both HP results as 0.470.470. Physical Fold testing was not performed.

The old D0089 regression fixture has 16 passing rules and one obsolete artwork assertion expecting `quick-stone.png`; the approved later selector uses the current Figma artwork instead. It is not reported as passing. Existing teardown CanvasItem/ObjectDB/resource-use warnings also remain. Final APK timings and publication evidence are recorded in `D:/workspace/roxhistory/build/qa-resume471`.

## Final APK and public release

Android **0.470.471** published from `ae3423bf21f6720cedf81f7f9d0f5f8f8cb5f972`. Full-package baseline stays **0.470.470**. Existing users receive the compatible signed PCK; no reinstall or native replacement is required. Manual APK: [Roxhistory_0.470.471.apk](https://github.com/byungho-cho/roxhistory/releases/download/v0.470.471/Roxhistory_0.470.471.apk), 879,443,072 bytes, SHA256 `fa6a9b8689edc4737a9c229188717ddb61aa9e8679943ae1d97b07ff6b39cc40`.

The exact final APK passes all 30 save/reload/setup/abandoned-battle checks. Original native 436 reference + the public cumulative 471 PCK also passes all 30. Public installer/pack/delta digests and source tag verified; 16 downloaded signed-catalog/tamper/policy/Windows invariant checks pass; all 3 difference recipes reconstruct their exact cumulative packs. Windows remains 0.452.462.

Three fresh desktop processes using the exact signed APK resources, saved 1-8 and a Han/Uram/Saebom party:

- Village resource preparation completes in 4.281 / 4.348 / 4.293 seconds, including the existing 2-second idle delay. This work occurs while the player is in the village.
- Once prepared, **preparation-button → ready scene: 302.849 / 293.792 / 290.654 ms**, median **293.792 ms**.
- Village roundtrip: 186.943 / 171.632 / 188.774 ms, median **186.943 ms**.
- This is a warm-entry measurement, not a reduction of cold 2.49-second resource work to 0.29 seconds. Physical Fold timings were not measured. Immediate input before prefetch completes, a different destination/party or memory-pressure cache eviction can still require loading. Main-thread scene creation remains; 0.1 second is not promised.

An old profile without the new destination key safely starts at 1-1 until its next setup is saved; a last-played destination from before this feature cannot be reconstructed from completion records. Recruitment lifetime/ownership policy is unchanged. Existing saves, progress and rewards remain in the same namespace; only battle setup is retained, never live combat progress.

The old D0089 artwork assertion was rerun against the original signed 470 APK: the same 16 passing checks and one `quick-stone.png` mismatch occur there. No automatic-entry/grain/count rule failed; the stale UI assertion is explicitly not claimed as passing. Details: `build/qa-resume471/verification-summary.json`. This is version 471, so no periodic version-tenth D: cleanup was due.
