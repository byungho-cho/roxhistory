# Village HUD final B / 0.470.490

Source: design00123 at E:/shared-handoff/design/00123-202612111343-마을_HUD_확정에셋 and dev00126 development instructions; Figma5845:367, high-fidelity5845:391 inspected without changing Figma. Local build/qa-village490 contains approved asset hashes, actual viewport captures and verification logs. No handoff copies.

## Applied

- B portrait with no pedestal; background alone80%, opaque art/text. Shared silver sheen for profile/quest/resource rail. Geometry uses1265×706 design units through a common proportional scale and actual safe-area inset. No global layout/safe-area change.
- Profile reads actual Han HeroGrowth XP/level, existing built_count()/3 settlement ratio; name reads existing state player_name/name if present, otherwise existing default 새벽. No invented player progression/save fields. New-game XP is correctly zero rather than the old fixed40% example.
- Quest glass, unframed scroll, current emphasis/next muted text, square translucent reward rows, supplied single-grain PNG/+actual quantity, live 모두받기(N). Existing tutorial, quest IDs/unlock, grant and save paths retained.
- Four same-yellow6px resource gauges and right-aligned live compact counts; supplied corn bundle and gem chest, one divider/no gem gauge. Silver GPS with transparent center, real live terrain/player projection; stone gear and centered lower map button preserve callbacks.
- Shared obsidian plinth for8 footer controls, existing main icons with supplied sizing, separate labels/hit targets. Stone48×78 collapse/expand fixed right edge, no construction overlap. ~.305s staggered slide, no scale bounce, retargetable from current pose on rapid taps. Construction-specific visibility preserved.
-13 byte-exact supplied PNGs imported. The unused standalone stone body and two reference composites are not runtime assets. Existing reused book/bow/gather/hero/bag/hut icons retained. Retired HUD-only old rail/ring/portrait preloads removed; shared construction/farm palettes and non-village corn consumers retained. No battle/town model or motion, camera, save-schema or reward arithmetic changes. Level-up media follow-up added below.
- Uses the instruction-permitted translucent-tone material rather than adding a live scene blur pass. Physical blur/performance comparison remains unverified.

## Verification and limits

Internal full-viewport checks cover1280×720,1280×966 and1600×720, real shortcut name/gap touch, collapse/expand+rapid taps, live profile,3 rewards, actual save-backed all-receipt/no double grant and construction restore. Latest target suite129 assertions. FirstQuests applicable save/reward prefix23 assertions passes. Original first_quests_tests.gd is NOT reported as passing: it fails obsolete build-menu animation/count expectations and accesses removed left_hint; headless execution also emits existing village mesh-blend diagnostics. Full source log retained, no unrelated gameplay rewritten to satisfy obsolete fixture. Initial QA-only guided-intro setup and text/font/layer issues were corrected before final exports.

Actual Android/Fold touch, audio, bright-ground device contrast and performance not physically tested. No Windows publication or native APK/EXE requested. Full Android baseline470 and Windows484 remain unchanged. Final packed/public verification and490 cleanup are recorded below.

Separate3320:92 five-row reward popup also uses the final glass skin, gold serif heading, translucent square rows, single grain/+quantity, live count footer and exact exported Figma X. Reuses existing quest/reward callbacks; native wood upgrade/journal dialogs unchanged.


## User recording follow-up: level-up idle cadence and water

User supplied Drive recording1msmbgTyB7q7xjytCYdCxLUYlJtKb9kq9 (59.54s,952×720). Downloaded through connected Drive, MD5 matches6843cd53ea5db13b2db99cd3bdef5b4c. Source inspection found: Han idle frames44..47 enter a different sword pose; other idle exports ping-pong native frames0..16..1 every32frames(1.333s), while Saebom's light is baked in each32-frame loop. Gahui waterReview source has the complete upper droplet but the old waterROI starts at330 and crops it.

User-authorized refinement is limited to five media files: Han idle keeps frames0..41, then premultiplied-alpha blends nearby standing poses41→0 over6frames, eliminating the unrelated sword tilt and closing the seam. Uram/Bau entire idle cadence is slowed3× with alpha-aware interpolation:12s clips/4s breathing cycles. Their approved colors/equipment light are retained and actions are unchanged. Saebom body keeps its original32-frame cadence, with one approved light pulse in an8s/192-frame loop and quiet original body frames between; no artificial still freeze. Gahui action reuses the approved exporter/native source and expands waterROI vertically330→150; complete droplet restored without inventing artwork. Canvas960 logical/packed960×1920,24fps,body600/foot480,880,display512 unchanged. Original handoff assets immutable; no paid generation. Shared party preview uses the same updated table. Action timing, voices, touch/swipe/hold, growth costs and separate background/foreground motion retained.

All five changed OGVs fully decode with expected frame counts, no canvas-edge touches, actual decoded bounds measured for the UI tests. Original native/color sources and the approved matte/composite functions are reused. Retouch generation/records/MD5/contact sheets are local QA only. Pillow11.3.0's official wheel was SHA256 checked and unpacked only into QA tools for the supplied exporter, never shipped in the game. Standard Theora9/g1 output retained. This adds media length; no native installer requirement.

Retouch media record:build/qa-village490/retouch-media-record.json. Full level-up test exercises entry/action/complete idle loop/tap/restart/pause/return/picker with the revised durations and newly measured bounds. Actual recording contains deliberate rapid taps and pause/resume test inputs; it is not a Fold performance or audio measurement.


## Published verification and tenth-version cleanup

Android **0.470.490** compatible cumulative updates published from source `2e9def6b60e6aef9edfa14e73d420ed3bc2bb07f` on2026-12-11 Asia/Seoul to the immutable436/433/379 channels, including489→490 differences. All three original reference+actual cumulative packages passed129 village UI/input/claim checks and37 real five-hero decoder/tap/return checks each, final six processes exit0. Source level-up166, source village129, separate applicable FirstQuests23 assertions passed. The original full legacy first-quest fixture is NOT claimed passing (obsolete BuildSideMenu fields/expectations, retained log).

Initial packed-village helper was a SceneTree attached as a Node; corrected QA-only adapter before final verification. A subsequent direct-OpenGL436 third-resize run stalled and was terminated; logs retained as packed-opengl3-436-stall.*, and no engine/rendering fix is claimed. The unchanged PCK then passed all129 assertions and normal exit on the project's normal ANGLE backend on all three channels. Packed playback37 each also passes direct OpenGL. Existing physics-space startup, ETC2 Windows fallback and renderer/ObjectDB cleanup diagnostics are recorded separately, not called warning-free. Physical Android/Fold/audio/thermal behavior remains unverified.

The final published scope of66 village code/import/cooked-image and level-up movie/start-still payloads per channel exactly matches the tested exports. Five revised raw movies match the measured retouch hashes. Whole packs are not claimed byte-identical to dry-run exports: only the already documented unrelated Han viewer compiler representation differs. Public GitHub commit, sizes/digests and downloaded catalogs verified; signed catalog/policy16 assertions passed. Actual client RDX1 reconstruction3/3 passed both before and after publication. QA-only64KiB source-search dispatcher reuses the official builder unchanged for large-media differences; client/format/repository release helpers unchanged. Public report:root build/postpublish-verification-0.470.490.json.

Patch-only policy is signed and requires no native reinstall. No APK/EXE, Windows update or handoff copy created. Android full470 and Windows patch484/full474/immutable444 baseline preserved.

Every-tenth-version490 cleanup completed once after publication verification: D free **203.60→204.81GiB**, recovered **1.21GiB (1,297,661,952bytes)**. Removed six byte-verified disposable QA reconstructions, preserving official489/490 packs, installers, baseline pins, rollback, source/assets, saves and keys. Three pre489 reconstructions differed from the final published pack and were deliberately retained. Do not repeat490 cleanup; exact before/after/hash/path evidence is build/qa-village490/cleanup-result.json.

Actual review:build/qa-village490/levelup/Levelup-5-Heroes-Actual-Game-490.mp4 (80.7s,silent,10fps). Intentional tap restarts/pause-resume are included; not a device-performance or audio recording. H264 encoder and Pillow tooling are QA-only and not packaged.
