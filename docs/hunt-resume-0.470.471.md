# Last hunting setup and village prefetch — 0.470.471

Full APK baseline remains **0.470.470**; current Android version is **0.470.471**, native versionCode 472. Windows public release remains 0.452.462. Immutable updater transport channels are unchanged.

The last selected/entered hunting destination is committed on preparation entry, selection/preparation exit, battle exit and app pause/close. Existing party selection storage is retained. Preparation cells are now saved even when the player leaves before starting a fight; automatic entry still commits grain/counts atomically through its existing path. No live combat HP, SP, timers, targets, casts or reward snapshots are saved or resumed.

Village entry and the hunting button restore the saved stable route ID before queuing the existing asynchronous manifest. Missing, corrupt, fractional, unknown or locked IDs fall back safely to 1-1. Chapter/visual slot is derived from the catalog instead of dividing reordered Chapter 1 route IDs. Existing ownership, first-challenge party restrictions and stage unlock rules remain. Hunting reset clears the saved destination. Codex replay and the hidden parry layout probe cannot change the real destination. A rejected save leaves the current setup and last committed state intact.

This hides preparation behind time spent in the village; it does not eliminate the resource work. Resources must actually finish loading before entering the battlefield. An immediate click, a different stage/party, or OS memory pressure may still need the bounded loader. The shared Han/Uram/Saebom dependency bundle is unchanged in this patch. Scene construction on the main thread remains, so 0.1s is not guaranteed.

Internal source verification: 30 actual setup/save/reload/placement/abandoned battle/corrupt ID/reset/failure cases, 49 preparation/party/cancel routes, 10 background-cache cases, 10 parry flow cases pass. Five characters × 1X/2X produce exactly the same casts, SP, complete hit ledger and both HP results as 0.470.470. Physical Fold testing was not performed.

The old D0089 regression fixture has 16 passing rules and one obsolete artwork assertion expecting `quick-stone.png`; the approved later selector uses the current Figma artwork instead. It is not reported as passing. Existing teardown CanvasItem/ObjectDB/resource-use warnings also remain. Final APK timings and publication evidence are recorded in `D:/workspace/roxhistory/build/qa-resume471`.
