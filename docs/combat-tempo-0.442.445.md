# Combat action tempo review — 0.442.445

Review builds for Android and Windows. No public release, update channel change, baseline promotion, or handoff duplication is authorized by this review task. Approved full Android baseline remains 0.379.442; the display/version line remains 0.442.*. Windows retains the 0.442.444 native update baseline.

| Hero | Basic | Normal | Ultimate |
|---|---:|---:|---:|
| Han | 1.5 | 1.3 | 1.0 |
| Uram | 1.5 | 1.6 | 1.3 ordinary slam only |
| Saebom | 1.25 | 1.2 | 1.5 |
| Gahui | 1.7 | 1.3 | 1.5 |
| Bau | 2.0 | 1.3 | 1.1 approved option 1 |

These factors multiply authored action seconds, after each action's existing speed. Battle 2X applies once in the owning battle. Independent post-basic rests, SP charge 4/4/3, costs, remaining SP, damage totals/counts/targets, 20-second taunt, 5-second buffs, stun and parry clocks remain in game seconds. Both the true first 1-1 route and shared campaign battle route use the same factors. No enemy action speed or campaign recruitment was changed.

User clarification explicitly approves Bau ultimate option 1 plus 1.1. Runtime adapts `review/skill_director.gd`, mode 1 variant 0, from `E:/shared-handoff/design/00096-202612071858-바우_걷기평타일반스킬_v38_확정`. Original vortex/lift/hold/slam/cracks/ring/fire-field and approved WAV are reused; filming-only fake health/damage, enemy positions, automatic sequence and extra sound are removed. The presentation emits one contact at authored 2.30 seconds; it does not own campaign damage. Basic/general remain v38. Geometry is allocated once before button playback.

Gahui final source is `D:/workspace/shared-handoff/_00089_20261206_가희_사냥모션1.0_최종확정`. Its final rig/FX/basic scripts and approved basic-80%, normal final stem and six-second ultimate WAV replace obsolete lab presentation/audio. Source models/data match the existing resources. First three normal shots use the approved basic stem; final shot uses the final stem. Heal audio starts at cast start, keeps source pitch and its six-second tail across natural return to idle/next attack, and stops on death/exit. Gahui and Bau remain locked in the campaign: only 1v1 and reusable presentation are verified, not a newly introduced campaign path.

Existing mixed action WAVs are split in memory at authored cue boundaries and scheduled by the accelerated action clock. Individual PCM sections retain source sample rate/pitch and duration; no whole-file acceleration is used. A two-millisecond runtime seam fade suppresses clicks. Original source files remain intact. Provenance hashes are in `combat-tempo-445-assets.json`.

Internal checks: combat_tempo_445 102/102, combat_tempo_labs_445 106/106, uram_v25_integration 47/47, bau_v38_integration 38/38, battle_controls_442 53/53. Includes 1X/2X contact times/counts, SP, independent basic rest, taunt/buff durations, ordinary slam/parry success/failure, repeated Bau casts, healing tail, first 1-1 tutorial/victory and three-hero replay. Uram late-contact fixture now disables the legitimately accelerated next basic when checking one cast for duplicates. Prior failing exploratory logs are preserved; final logs are separate. Existing battle-controls harness reports ObjectDB instances at teardown; this is recorded separately from its successful gameplay assertions.

Physical Fold testing was not performed (user default). Subjective first-skill wait/heat/touch response on a physical device remains unverified. GPU comparison and compiled-package verification are recorded in the build review report after exports.
