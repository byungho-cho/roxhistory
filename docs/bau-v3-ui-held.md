# Held changes after Android 0.452.454

**RELEASE HOLD — user requested implementation and internal review only.** No new APK/EXE, PCK channel update, release tag or handoff distribution is created. Project version remains the published baseline 0.452.454; allocate the next patch number only when the combined release is authorized.

## Bau V3

Approved handoff: `E:/shared-handoff/design/00107-202612081800-바우_V3_체형색면_v1_최종확정/01_개발_패치_지시문.md`.
The three exact approved GLBs and palette/shader are added under `game/design_bau_v3`. Combat/listening/travel choose V3 together in new-model mode; the existing models and saved legacy preference are preserved. Palette application occurs on each instantiated model after tree attachment. Shared toon styling preserves these shader materials. Totem meshes and their ties are excluded. No style_controller/deform/build_mesh, filming overrides, HP overrides or mesh-array transplantation is used.

Direct semantic GLB comparison against all three previous models confirms unchanged 21-joint skeleton, inverse bind matrices, skin weights/joint arrays, every animation sampler and all totem positions/normals. Combat retains 12 clips; listening/travel retain 4 each. Source hashes are recorded in bau-v3-held-assets.json. ApprovedV38 and ultimate option one, event timing, damage/SP, sounds, VFX, walking/stop correction and preparation/combat camera/foot scale remain unchanged.

## Party picker and temporary recruitment

Han uses the existing approved level-up idle/action animation again; the live 3D picker is no longer instantiated. Entry previews the first party member, or Han for an empty party. Existing per-row preview interaction remains separate from deployment checkmarks.

Unowned Gahui/Bau recruitment badges open the common confirmation popup. Confirm unlocks the hero for selection; X/backdrop/System Back cancel without a grant. Repeated confirmation is guarded, the picker keeps its modal input ownership, and the roster/count/checkmark refresh after confirmation. Missing Uram/Gahui still-image references fall back to their existing approved animated clips without fabricating art.

Temporary grants exist only in process memory for debug/review builds and are never written into campaign recruitment. They reset when the application restarts and are unavailable in a normal release runtime. Real gacha, currency spending and recruitment story changes are not implemented. Valid deployed party selections keep the existing save/validation rules.

## Skill controls and ready electricity

Only normal/ultimate skill visuals grow 1.5x: normal 47 -> 70.5, ultimate 62.7 -> 94.05 native units. The existing .75 right-panel scale, 118-unit portrait and 23-unit orb remain unchanged. Icon masks, surfaces, rims and hit regions follow the new sizes. The normal icon also invokes the same normal-skill action as the portrait. Circular hit regions have separated gaps; row pitch increases to avoid overlap with adjacent heroes. Both hunting and the direct parry fixture use the common dimensions.

The original jagged travelling electric-streak recipe is reused with a circular path, including its three moving heads and original speed. General readiness lights both portrait and normal icon; ultimate readiness lights the ultimate circle. Input-locked or dead heroes do not show cast-ready electricity. Ready SVG rims remain; icon centres do not flash. Non-ready artwork stays at the current 30% opacity until the user supplies separate disabled assets.

The old-model toggle now reuses the existing SettingsSwitch component while preserving selection storage and scope.

## Internal verification

- Bau actual solo battle new/previous comparison: **153 checks, zero failures**. Real HUD input and natural SP; identical complete hit ledgers, damage and event timestamps. Three model sources, shader ownership, protected equipment and idempotence checked in preparation and battle.
- Circular input tests: **524 checks, zero failures**, across four scales. Enlarged icon/portrait/ultimate centre/edges, corners, separated circles, adjacent heroes, drag/cancel/disabled and rapid taps.
- Party picker/temporary recruit/model switch tests: **37 checks, zero failures**. Includes Saebom-first entry, Han original clips, empty fallback, both recruit buttons, cancellation and System Back, Bau-only selection, no saved recruitment mutation and real settings switch persistence.
- Native pixel tests: **5 checks, zero failures**, verifying moving electricity, unchanged portrait centre and stopping for unavailable/locked/dead states.
- Formation/story regression: **78 checks, zero failures** after missing Gahui still-image reference was corrected.
- Direct parry/style/cleanup regression: **23 checks, zero failures**, including 61+ seconds, restart and return.

Actual game movie: `E:/RoxHistory/Renders/BauV3-Held/Bau-V3-Actual-Hunt.mp4` — 1280x720, 60fps, 20.58 seconds, game HUD/audio, normal speed and actual battle stats. Preparation -> movement -> three two-hit basics -> 2SP -> natural recharge -> approved 3SP and recovery. No forced SP or filming timeline ships. Frame captures in the same render folder include preparation, skill, restored Han animation, recruit popup and all four charge states.

Physical Android/Fold checks and Android export/pack validation are not performed under this work-only hold. Native GPU shader and gameplay checks are not presented as mobile performance approval. Existing CanvasItem/ObjectDB shutdown cleanup warnings remain. The first editor import emitted checksum diagnostics on unrelated existing Gahui texture imports; the final native game tests have no script/resource errors. Logs/audits: `E:/RoxHistory/Scratch/BauV3-Held`.

## Release authorization

The user subsequently authorized immediate publication of this combined bundle. Android release **0.452.455**, native code **456**, public full baseline **0.452.452**. The earlier hold above records the implementation-stage status and is now superseded by that authorization. Physical testing remains opt-in; disabled artwork remains awaiting delivery. Final APK/PCK checks and publication readback are recorded in the repository build release records.

## Final live-control boundary check — 0.452.456

After the 455 PCK channels had been published, an additional live three-hero capture exposed the expanded column overlapping AUTO/2X and the bottom lock. The 455 artifacts are retained, not replaced. The final APK and compatible channels roll forward to **0.452.456**, native code **457**, full baseline still **0.452.452**.

Portrait and orb sizes and the 1.5x skill sizes are unchanged. The two skill circles are staggered more horizontally, row pitch is 166 native units (times the unchanged .75 panel scale), and the orb moves slightly right to retain a clear gap. The column now fits between the existing top controls and bottom lock, without moving those controls or changing the right anchor. The shared parry column follows the same dimensions. A new real three-hero test checks all 36 portrait/skill versus AUTO, speed, settings and lock rectangles, with a minimum 2-unit input gap; 36 checks pass. The updated four-scale circular input suite passes all 524 checks.
