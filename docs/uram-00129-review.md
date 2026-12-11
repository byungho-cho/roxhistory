Published in Android0.470.496 on2026-12-12. The internal-only status below records the earlier review stage; see uram-0.470.496.md for publication verification.

# Uram design00129 — applied, internal review only

Authority: `E:/shared-handoff/design/00129-202612120732-우람_캐주얼채색_권기_축기08초_확정/01_개발_패치_지시문.md`.

Public Android remains0.470.495, Windows0.470.494. No version bump, package export, installer, push or release was performed. Await the user's separate deployment instruction.

## Application

The provided Uram spatial shader is connected through the existing `uram_style` creation watcher and mesh/material cache. Original color maps, base color, body mask and bind-height COLOR.r remain intact. The existing watcher excludes unshaded/emissive/transparent source materials, preserving glowing shield parts and skill effects. Geometry, skin, bones, pose data, camera, actor size, render density, original sound files, other hero styling and deer coloring are untouched. No whole-scene UPDATE_ALWAYS or design-review visual adapter is copied.

The reference right/left three-layer fists use the actual caster slot, hand bones and selected victim. Clear gold line leads the0.105s delayed broad air layer and0.20s delayed shallow floor effect. All supplied shaders are reused; each living caster lazily creates8 cached sprite/material pairs and reuses them rather than constructing resources on each hit. Old thin basic ribbons are suppressed; original ultimate/plant/debris paths remain. Sim-clock expiry, pause, interruption/death cleanup and reduced/OFF quality are respected.

Only the taunt windup is compressed: new authored0..1.28 maps to original0..1.92 by×1.5, subsequent ages map by+0.64. The body and taunt spirit/fire/pressure share the same source-age mapper. Contact is authored1.42 and end2.31, producing0.8875s contact and1.44375s full action at the existing1.6 skill tempo; windup is exactly0.8s. Existing next-action scheduling receives the shorter duration while retaining the same rest calculation. Global2X is still applied once by the battle owner. Sound is the existing cue emitted at the actual earlier taunt contact, with the WAV unchanged. TAUNT_SETTLE0.5s, taunt20s, guard5s and existing damage/SP are unchanged.

The existing selector intentionally excludes an enemy already attacking Uram. Therefore a Uram-only flower-deer fixture can show the complete taunt animation without an eligible taunt target/contact sound. This behavior was preserved, not replaced with forced targeting. A separate two-hero valid-target fixture verifies actual damage, sound and durations. Ordinary ultimate is triggered when no existing parry candidate is pending; the normal parry selection branch is preserved.

## Internal results

Root evidence: `D:/workspace/roxhistory/build/qa-uram-00129` (`verification.json`).

- Final1x34 and final2x34 assertions, zero failures and recorded exit0. Covers complete naturally charged solo sequence, unchanged first3 basic HP totals,2SP/3SP,0.8s windup and0.8875s actual contact, shorter recovery, valid two-hero taunt damage/sound and unchanged durations, repeated pool reuse, no duplicate old ribbons, pause, quality and cleanup.
- Rendered existing1-5 parry regression87 assertions, zero failures/exit0. Both speeds and original production rules remain passing.
- Actual2v1/3v2 regression49 assertions, zero failures/exit0. Current rear-support behavior is retained. New output is in `multi/`; the older fixture's original captures/trace were restored byte-for-byte after use.
- Full-frame solo recording21 assertions, zero failures/exit0;765 frames at30fps,25.5s. `Uram-Approved-00129-FullSet.mp4` shows preparation→approach→basic sets→taunt→ordinary ultimate→return. Test-only endurance HP and scheduled manual input permit the sequence; neither was copied into production.
- Total225 final assertions. Source manifest and byte-identical unchanged rule methods are recorded separately. Shader/material/VFX objects remain scoped to their owning actor/battle.

Godot's desktop movie-export average CPU/GPU render times were2.76/2.33ms per frame. These are only observations of this1v1 export, not an Android or multi-character performance benchmark. The bounded pool and multi-character gameplay were verified; physical Fold, thermal behavior, device audio and sustained performance were not.

## Retained diagnostics and preliminary fixtures

The first solo test incorrectly expected an already-targeting enemy to accept a taunt and assumed every ultimate input selected a slam. Those fixture assumptions were corrected without changing selection/parry rules. An early QA script read stats after replacing/freeing its old battle; the snapshot was moved before the scene replacement. Their logs remain, and their runs are not presented as passing.

The initial headless parry run completed87 gameplay assertions but emitted unsupported/dummy-renderer material-surface errors. It was rerun with the desktop renderer, yielding87 assertions/exit0 and an empty error log. App-based fixtures retain the existing `world.restore_clear_position` null physics-space diagnostic during rapid test-only scene resets, and CanvasItem/ObjectDB shutdown warnings. These are documented separately; no claim of an entirely warning/error-free engine log or physical Android verification is made.
