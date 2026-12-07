# Han v14 integration — Android 0.442.448

Approved source: `E:/shared-handoff/design/00099-202612080656-한결_색감비례관절_v14_최종확정`. All five runtime files were checked against its manifest and copied unchanged into `game/design_han_v14/`. Models/reference/review/preview projects are not copied into production. Source started at released 0.442.447, preserving its circular HUD and hunting selection corrections.

## Integration

The shared native Han binder first builds the existing HoldRight grip, then compares the semantic mesh fingerprint before applying the approved baked color mask and materials. Original textures remain imported resources; no runtime JPG mask generation is included. Transparent/emissive VFX are excluded by the approved material adapter.

Each model stores its original display pivot scale and applies X/Z 1.232, Y 1 once. A single late pose tick at priority 10000 runs after animation/IK/weapon sampling, at most once per rendered frame and only after a new pose was sampled. Callers only supply the existing attack state; none additionally apply the core. The same binder serves preparation, solo hunting, campaign stages, the persistent 1v1 motion laboratory and the older shared 1v1 battle view. Teardown restores the owning pivot and resets the core; a replacement model does not inherit multiplied scale.

No damage, SP, motion tempo, unlock, weapon length, VFX/audio assets, other hero palettes, lighting policy or viewport quality policy is changed. Approved shaders and pose math remain byte-identical to the handoff. Android-only release; the Windows installer and Windows update catalog remain at 0.442.447. Full Android package baseline remains 442; legacy transport identifiers/signing remain unchanged.

## Internal renderer validation

- `han_v14_integration.gd`: 17 checks pass on the actual Compatibility renderer, including mesh/UV/skin/HoldRight identity, palette shader, pivot proportion, single late application, no paused accumulation, ankle preservation, wrist error <=1mm, shoulder/arm correction, repeated transitions and teardown/rebind.
- `battle_controls_442.gd`: 53 checks pass with the renderer, including first 1-1 manual skill/victory and recruited replay AUTO/1X/2X/SP/quick deployment.
- `combat_tempo_445.gd`: 102 checks pass; existing 1X/2X contacts, costs and tempo remain unchanged.
- Campaign coverage: 74 assertions across 1-2 through 1-10 and recruited 1-1. The same two pre-existing assertions fail on both unmodified published 0.442.447 and this source (`ordinary recovery has no idle gap`, 1-2 and 1-10). Those older checks compare unscaled actor duration after the already shipped action-tempo changes. They are not reported as passing; timing behavior was not changed to satisfy them.
- A no-renderer attempt cannot read the native blend-shape fingerprint reliably and produces RenderingServer errors. The new mesh/pose test explicitly requires a renderer and skips that unsupported path; final mesh/pose, campaign, combat and video verification uses the renderer. Existing full-app ObjectDB teardown warnings remain. No physical Fold or Android performance certification is claimed.

## Test videos

`E:/RoxHistory/Renders/Han-v14-448/Han-v14-Actual-Hunt-0.442.448.mp4`: actual 1-1 replay, saved test progression legitimately completed, Han alone versus one flower deer, preparation -> travel -> automatic attacks -> real 2SP -> natural SP charge/automatic attacks -> normally unlocked 3SP. The first-attempt ultimate lock is unchanged. Extra automatic attacks continue during charging; the final target dies to the ultimate. No balance/HP tuning is used for this hunting recording. The delivered clip trims only the extra victory hold at the end.

`E:/RoxHistory/Renders/Han-v14-448/Han-v14-1v1-0.442.448.mp4`: existing 1v1 laboratory, one visible Han and one flower deer, walk -> ready -> idle -> three attacks -> normal skill -> three attacks -> ultimate -> idle. Its existing disposable 10000 HP target and per-button rewind are laboratory behavior, not production tuning. Per-action metrics confirm actual shoulder corrections and wrist error below 1mm; the final idle resets those per-fixture metrics as intended.

Both videos are 1280×720, 30fps, 1X, original game camera/HUD/audio. Exported MP4 audio is non-silent stereo AAC; sound assets are unchanged. Logs, original recording intermediates and per-action JSON are in `E:/RoxHistory/Scratch/Han-v14-448`. No handoff copies were requested.
