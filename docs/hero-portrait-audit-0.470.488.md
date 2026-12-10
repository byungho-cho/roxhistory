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

Physical Fold and device visual quality are unverified under the user's internal-QA release policy. Full-body Saebom/Bau level-up movies are unchanged and remain the separate previously reported asset task. Windows484 and Android full baseline470 remain unchanged. Final combat regression, packed checks and public release evidence will be appended.
