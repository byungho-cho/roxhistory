# Windows cumulative patch 0.470.491

Windows-only catch-up requested2026-12-11 Asia/Seoul. Published source `20287cb238d3aebf6171c5c1ba33c27cc94c6913` has the same entire game tree as Android491 functional source `358facb4a337f579394c3de76d6e4fbfa7dde098`; no gameplay changes were introduced for release maintenance. Includes485–491 Han results, level-up UI/five approved casual motion pairs and idle refinements, Saebom buff veils, portrait registry and final village HUD.

## Distribution

Preserves immutable `windows-patches-0.442.444`, runtime `godot-4.5.1-windows-444`, exact444 published reference/pin, existing full444/474 EXEs and all previous release assets. No new APK/EXE, baseline bump, Android publication or handoff copy. Windows491 is a cumulative PCK and a difference recipe from the last published Windows484 head, skipping unpublished Windows versions.

Artifact:`build/windows-channel-0.442.444/patch-491/Roxhistory_0.442.444_to_0.470.491.pck`, 174,937,964bytes, SHA256`92376b052b9ffcaad87243ade3668fcac72d6edf9769f1743e50c08dd2a8d95a`. Delta(s):[{"from_version": "0.470.484", "from_commit": "64b7d9c2311aa711eaabfd4cb57391d1b62b9cbd", "from_sha256": "e384f6949fe30b600c1b474e3616d48063e30c1b7aced110207b4c7e114851de", "file": "Roxhistory_0.442.444_0.470.484_to_0.470.491.rdx", "size": 97605624, "sha256": "bcaef182f657dd33be257484fe4b1ff5bfd9cab80bab2ad66e1ea2789b414bd5"}].

## Verification and limits

Both actual444 and474 native EXEs match their pinned hashes and mount the signed491 cache before loading the game. Native474: five-hero level-up37, village129, portraits143, Han victory24/defeat25 and Saebom manual buff28. Native444: five-hero level-up37. Total423 assertions, all seven processes exit0. These are internal actual-Windows tests with isolated profiles under root build/, not full-game or audio/thermal approval.

The patched444 and474 references produce exactly3,992 effective resource payloads with no missing/extra/changed entries after tombstones. All five current idle media hashes exactly match Android491. Tested/published scoped resources exact:{'total': 1721, 'scoped_exact': 36, 'export_only_changes': {'added': [], 'removed': [], 'changed': []}}. Full packs are not called byte-identical when an unrelated UID-cache/Han-viewer compiler representation changes. Fresh published native474 signed startup/level-up37 also passes and exits0.

Public source, PCK/delta sizes and digests and freshly downloaded Windows catalog verified. Client signatures/tamper4 checks and exact RDX1 reconstruction from484 passed before and after publication. Android491's three catalogs and signed no-reinstall policy were freshly downloaded and verified unchanged. Evidence:root build/qa-windows491 and build/postpublish-verification-0.470.491-windows.json.

Two QA runner issues were corrected before release: an inherited empty LASTEXITCODE incorrectly rejected successful client checks, and an un-restored isolated APPDATA hid the normal GitHub CLI login. The resulting aborted export left a stale local manifest, so staging was rebuilt and compared against tested payloads before publishing. Rejected helper logs are retained. No491 channel/catalog was published by those aborted attempts, and no game code was changed to work around the runner issues.

Existing physics-space/ObjectDB/RID cleanup diagnostics remain in logs; they are not described as warning-free. Older legacy fixture shutdown access violations were not rerun or recategorized. No491 tenth-version cleanup is due; do not repeat490 cleanup.
