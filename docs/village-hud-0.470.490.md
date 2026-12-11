# Village HUD final B / 0.470.490

Source: design00123 at E:/shared-handoff/design/00123-202612111343-마을_HUD_확정에셋 and dev00126 development instructions; Figma5845:367, high-fidelity5845:391 inspected without changing Figma. Local build/qa-village490 contains approved asset hashes, actual viewport captures and verification logs. No handoff copies.

## Applied

- B portrait with no pedestal; background alone80%, opaque art/text. Shared silver sheen for profile/quest/resource rail. Geometry uses1265×706 design units through a common proportional scale and actual safe-area inset. No global layout/safe-area change.
- Profile reads actual Han HeroGrowth XP/level, existing built_count()/3 settlement ratio; name reads existing state player_name/name if present, otherwise existing default 새벽. No invented player progression/save fields. New-game XP is correctly zero rather than the old fixed40% example.
- Quest glass, unframed scroll, current emphasis/next muted text, square translucent reward rows, supplied single-grain PNG/+actual quantity, live 모두받기(N). Existing tutorial, quest IDs/unlock, grant and save paths retained.
- Four same-yellow6px resource gauges and right-aligned live compact counts; supplied corn bundle and gem chest, one divider/no gem gauge. Silver GPS with transparent center, real live terrain/player projection; stone gear and centered lower map button preserve callbacks.
- Shared obsidian plinth for8 footer controls, existing main icons with supplied sizing, separate labels/hit targets. Stone48×78 collapse/expand fixed right edge, no construction overlap. ~.305s staggered slide, no scale bounce, retargetable from current pose on rapid taps. Construction-specific visibility preserved.
-13 byte-exact supplied PNGs imported. The unused standalone stone body and two reference composites are not runtime assets. Existing reused book/bow/gather/hero/bag/hut icons retained. Retired HUD-only old rail/ring/portrait preloads removed; shared construction/farm palettes and non-village corn consumers retained. No battle, character model/motion, camera, save-schema or reward arithmetic changes.
- Uses the instruction-permitted translucent-tone material rather than adding a live scene blur pass. Physical blur/performance comparison remains unverified.

## Verification and limits

Internal full-viewport checks cover1280×720,1280×966 and1600×720, real shortcut name/gap touch, collapse/expand+rapid taps, live profile,3 rewards, actual save-backed all-receipt/no double grant and construction restore. Latest target suite117 assertions. FirstQuests applicable save/reward prefix23 assertions passes. Original first_quests_tests.gd is NOT reported as passing: it fails obsolete build-menu animation/count expectations and accesses removed left_hint; headless execution also emits existing village mesh-blend diagnostics. Full source log retained, no unrelated gameplay rewritten to satisfy obsolete fixture. Initial QA-only guided-intro setup and text/font/layer issues were corrected before final exports.

Actual Android/Fold touch, audio, bright-ground device contrast and performance not physically tested. No Windows publication or native APK/EXE requested. Full Android baseline470 and Windows484 remain unchanged. Final packed/public verification and490 cleanup appended after publication.
