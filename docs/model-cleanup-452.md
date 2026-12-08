# Android full package 0.452.452

Public baseline: **0.452.452**, Android code **453**. Existing signing key and immutable 379/433/436 update transports remain unchanged. The current public baseline and APK-copy link both move to 452; old release records remain intact. Windows is not part of this release.

## Source cleanup

The exact deleted file hashes are recorded in `model-cleanup-452-files.json`. Reachability follows Godot dependencies, literal resources, dynamic folders and runtime catalogs. Font licenses, originals in the design handoff, Git history, signing material, saves and published installers are preserved.

Removed: retired spear Han, obsolete Uram visible equipment, Saebom rope/stone projectile renderer and restored-pouch routes, obsolete videos and all non-parry laboratory interfaces. Three mesh-free skeleton/animation drivers preserve shared timing and bone queries without retaining old bodies, weapons or textures. Animation IDs inside those drivers are compatibility labels, not accessible old attacks.

New model selection defaults to Han v3 10k and chestnut deer; Uram applies approved 00103 color planes at rig creation. The old-model switch uses the immediately previous approved v14 Han/closed-fist Uram/current approved Saebom, Gahui and Bau. It cannot restore the retired spear, club or sling. Cached Uram meshes and per-instance materials cover later-created action rigs without frame-by-frame surface copies. The party picker now uses a live Han model instead of retired video previews.

Laboratory entry opens only the existing disposable 1-5 parry fixture. Restart and exit remain; no 1v1 selector or other laboratory entry remains. Production stage 1-5 retains its 60-second limit.

## Internal gameplay verification

- Five solo heroes, no-Han party, first-stage story joins and review ownership isolation: 78 checks passed.
- Production ownership/formation paths: 22 checks passed.
- AUTO/2X/quick deployment, fresh 1-1 manual skill and three-hero replay through victory: 53 checks passed.
- Mesh-free drivers, all Uram action styles, style cache reuse, direct parry entry, 61+ seconds, restart/return, campaign deadline: 23 checks passed.
- Actual on-screen old-model button OFF→ON→OFF, asynchronous hunt preparation, live battle Han selection and no visible Saebom sling: 45 checks passed, with captures.

These are desktop GPU/internal checks, not Fold measurements. Physical-device QA was not requested and has not been performed. Test harness shutdown still reports existing CanvasItem/ObjectDB leak warnings; no gameplay script errors occur in the passing runs. Retired lab tests are not claimed to pass. APK build/signature and public update verification are reported separately in build records.

Handoff sources: E:/shared-handoff/design/00101-202612081051-한결_v3_1만폴리_꽃사슴_개발인계 and E:/shared-handoff/design/00103-202612081305-우람_한결v3색면통일_v1_최종확정. No distribution copies are made to shared-handoff.
