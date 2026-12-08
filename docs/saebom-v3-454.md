# Saebom V3 body and color — 0.452.454

Source: `E:/shared-handoff/design/00106-202612081442-새봄_V3_체형채색_개발인계/01_개발_패치_지시문.md`.
Android only. Public full-package baseline remains **0.452.452**; native version code is **455**. The user's explicit release request overrides the handoff's report-before-release default. No handoff duplicates are created.

## Implementation

The exact approved 12,000-triangle / 24-bone GLB and color shader/atlas helper are retained byte-for-byte. GLB SHA-256: `282356e67d9e70b64ba276dfd46099f60bebd3d4a686a6640c8319754895c8ad`. The generated albedo PNG is Godot's import dependency, not a repainted asset. The separate dagger GLB is not duplicated: the approved GoldDaggerGrip is reused once at the retargeted hand.

The existing FieldRig remains the animation donor. The supplied global rest/pose mapping, limb-chain, head and wrist alignment, forearm smoothing and blendshape rules are retained. The production adapter preloads the imported PackedScene (export-safe, unlike raw file GLTF parsing), caches mesh references and follows the donor's manual seek. Synchronous pose updates also make initial size measurements current. A late process-priority visibility guard keeps the donor meshes hidden. Body, knife and adapter follow the existing mount lifetime; disposal hides the complete mount and releases its light and metadata.

The scale is calculated from the donor: approximately 0.84673115983111 in the approved camera, not a global hardcoded multiplier. The visible V3 skeleton supplies the preparation/combat height measurement. Default new-model selection uses V3 in every shared hunting path; the existing explicit previous-approved-model comparison remains available. No retired sling/spear asset or deleted laboratory is restored.

ArcReview v25 paths, hide/arrival timing, effects and the stationary Geumhak remain unchanged. At the existing visible warp endpoints the V3 3D body replaces the old-outfit hybrid sprite; no duplicate outfit is drawn. Animation clips, playback multipliers, hit events, damage, SP, skill dim, sound files and sound triggers are unchanged.

## Internal verification

- `tests/saebom_v3_integration.gd`: 162 checks, zero failures. Actual solo Saebom versus one flower deer; real HUD skill requests, existing stats and natural SP. New and previous approved bodies have exactly equal damage ledgers AND contact timestamps. All 24 bones resolve, poses remain finite through movement/basic/warp/support ultimate, original meshes stay hidden, preparation/combat visible heights match within 0.1 screen unit.
- `tests/free_formation_review.gd`: 78 checks, zero failures. Includes solo selections, Han-free parties and first-story join/control paths.
- `tests/model_cleanup_452.gd`: parry/retired-mesh/style regression, result in release QA record.
- Native GPU actual-game movie: `E:/RoxHistory/Renders/SaebomV3-454/Saebom-V3-Actual-Hunt.mp4`. 1280x720, 60fps, 20.63 seconds, 35°/25° camera, game HUD and game audio (verified non-silent, peak -8.9dB). Preparation, movement, three basics, 2SP warp, natural refill/basic attacks, 3SP support and post-ultimate basic recovery. More than three basics occur while naturally waiting for 3SP; no forced SP or filming timeline is shipped.
- Body, shoulders, sandals and single dagger inspected in native preparation and warp captures. Source GLB/shader hashes match the handoff manifest.

Existing engine shutdown CanvasItem/ObjectDB cleanup diagnostics remain. Parallel native test instances also logged a host WASAPI device-open failure; the separately recorded actual-game movie has valid sound and no script errors. These diagnostics are not described as passing. Physical Fold GPU/performance/thermal verification is not performed under the user's internal-verification release policy.

Publication requires Android APK identity/signature, all three existing compatible PCK channels, delta round trips and signed public-manifest readback. Final hashes, commit and post-publication results live in the repository build release records.
