# Five-hero portrait audit — 0.470.488

Scope: Han/Uram/Saebom/Gahui/Bau identity portraits across level-up, party roster/replacement, selected slots, preparation, VS, combat HUD, result participant shortcuts and village focus. Character full-body videos/models, chief/resident portraits, animated character sprites, skill icons and gameplay are outside this request.

## Verified sources and correction

- Five V3 chest PNGs in00117 handoff are byte-identical to `assets/ui/hunt-integrated-00117/*_normal_v3_chest.png`. Five face-centered PNGs in design00110 match the handoff bytes and each mapping manifestSHA1. Existing ten assets are reused; none regenerated or cropped from a whole Figma screenshot.
- Important correction to the preceding chat: `00124.../05_bau-levelup-update/bau-levelup-roster-portrait.png` is named Bau but visibly depicts Uram with horned skull helmet/shield, as does its `bau-source.png`. The earlier filename-only claim that this is a missing Bau portrait replacement was incorrect. This mislabeled file is not applied to Bau or spread to other screens. The approved actual Bau portrait in00110/00117 remains canonical. A genuinely new Bau-specific revision requires a corrected source asset.
- The two approved framings are preserved: V3 busts for larger level-up/HUD/VS portraits, face-centered crops for roster rows and small selected cards. They depict the same approved identities; combat KO art remains its separately approved state. No arbitrary conversion of a roster-only background PNG into combat art.

## Changes and use sites

| Surface | Finding / final source |
| --- | --- |
| Level-up five cards | Already V3. Now alias the common `hero_portrait_art.NORMAL`; original five files preserved. |
| Party roster rows | Already approved00110 transparent faces. Preserved. |
| Party selected footer | Old300px crop measurements applied to newer images and old locked-head fallback remained. Now uses the exact same approved face textures as roster rows, with no second crop. Selection/ownership logic unchanged. |
| Preparation selected cards | Old Han-specific portrait and old three-head atlas / legacy Gahui/Bau HUD art remained. All five now use approved face crops. |
| Preparation and battle power headers | Already V3. Preserved through the shared normal registry. |
| VS and legacy small ally header | Old Han special case / old atlas remained. Now shared V3 busts for all five. Existing tint, mask, layout and animation retained. |
| Combat/parry laboratory HUD | Already V3; aliases the same common normal registry. KO art, shader state and all input mappings unchanged. |
| Result participant portraits | Already live V3 / dead approvedKO. Preserved and verified for all five. |
| Village find-Han shortcut | Old test-roster Han remained. Now canonical V3 Han, same existing circle shader and interaction. |

Removed obsolete portrait constants/preloads from active preparation and footer paths, not historical files or published native reference assets. `hero_portrait_art.gd` centralizes the existing normal textures and loads face crops by approved paths only when needed; it does not preload unused KO/VFX controllers or introduce duplicate image copies.

## Internal verification

Root QA `D:/workspace/roxhistory/build/qa-portraits488`: ten source hashes, before-use-site inventory, corrected portrait comparison and actual whole-screen captures. `hero_portrait_audit_488.gd`143 assertions passed at1280×720 and1280×966. Checks actual level-up cards, five normal/KO HUD identities, preparation cards/headers/VS source, party rows/selected slots, current-art lock dimming, selection/remove behavior and its existing canonical sort, result participant normal/KO and village focus. Controlled test recruits/party states are not written to production ownership.

Initial fixture incorrectly expected removing/re-adding a hero to preserve an unsorted input list; the existing UI intentionally sorts by hero order. Corrected the fixture expectation without changing gameplay. Initial logs are retained as `source-before-fixture-order-fix.*`. Existing village physics-space and renderer/ObjectDB cleanup diagnostics remain; no claim of a warning-free engine.

Physical Fold and device visual quality are unverified under the user's internal-QA release policy. Full-body Saebom/Bau level-up movies are unchanged and remain the separate previously reported asset task. Windows484 and Android full baseline470 remain unchanged. 

## Published and packed verification

Android0.470.488 cumulative compatible PCK updates published to immutable436/433/379 channels from source `296752baa2464ab993dd0c025d42a94fc2b40a42`, with487→488 deltas. No APK/EXE generated. Existing combat regression195 assertions passed; source portrait audit143 passed. Each actual native-reference-plus-cumulative package passed143 assertions, final three processes exit0. All429 packed portrait/selection/state assertions passed; published scoped registry/controller payloads exactly match tested packages. Existing viewer exporter-only differences, where present, are recorded in `payload-verification.json`, not described as entire-pack byte identity.

An initial436 packed run passed143 assertions then encountered a Windows graphics cleanup access violation on normal quit. Retained `packed-436-shutdown-av.*` logs are not labelled a clean pass. An unchanged-package rerun exited0; subsequent433/379 harness runs allowed30frames plus1s of village idle before the same actual user-quit path. This is verification-harness settling, not a game shutdown fix. Physics-space, ETC2-to-RGBA on the PC GPU and renderer/ObjectDB cleanup diagnostics remain separate from gameplay/UI assertions.

Also byte-checked the ten hit/KO PNGs against latest00120 handoff; all match. Those remain unchanged, with KO-only display policy preserved. No mislabeled00124 Bau/Uram file was copied into game assets.

Public source, asset digests/sizes and downloaded catalogs verified. Signed catalogs/policy16 and exact delta reconstruction3 assertions passed. Signed policy is compatible-PCK-only with no forced reinstall. Root public report: `build/postpublish-verification-0.470.488.json`. Android full470 and Windows0.470.484/full474/immutable444 channels unchanged; Windows was not requested in this task. No handoff copies or tenth-version cleanup for488.

