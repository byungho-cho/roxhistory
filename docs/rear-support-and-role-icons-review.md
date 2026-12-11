Published in combined Android0.470.495 on2026-12-12; the internal review and historical hold below describe the pre-release stage. See combined-combat-0.470.495.md.

# Rear support and combat-type badges — pending internal review

Status: implemented, internally verified, deployment held at the user's request. Public Android and Windows remain **0.470.494**. No version metadata, release notes, APK/EXE/PCK, public channel or handoff copies changed.

## Changes

- Free-formation battles prefer living front-row melee heroes as ordinary enemy targets. Actual preparation cell depth determines the front line; same-depth ties use proximity. A committed engagement keeps that front target until death. Existing Uram taunt and story teaching priorities remain above this rule.
- Saebom takes a stable diagonal rear position relative to the front partner, rather than standing directly behind their body. Only her opening destination and ordinary positioning change. Her ranged reach covers that position; solo behavior and the parry lab remain unchanged.
- Existing approved general-skill snapshots and return animation restore Saebom to her rear casting position. Motion, damage, hit count/timing, SP and sound were not replaced.
- Preparation badges now use the hero ID: Han melee, Uram tank, Saebom ranged, Gahui healer, Bau shaman. Previously slots 2/3/4 shared the ranged badge. Existing role textures are reused, with healer/shaman included in the preparation resource list.

## Internal checks

Evidence: `D:/workspace/roxhistory/build/qa-rear-support-review`.

| Check | Result |
|---|---|
| 1x 2v1 Han/Saebom, 2v1 Uram/Saebom, 3v2 | 49 assertions, 0 failures (`review3.log`) |
| Same cases at 2x | 49 assertions, 0 failures (`review-2x.log`) |
| Existing Han/Saebom solo full-set regression | 29 assertions, 0 failures (`solo.log`) |
| Normal-stat 2v1 at 1x and 3v2 at 2x through results | 16 assertions, 0 failures; both victory (`actual-bouts.log`) |
| Visible preparation icons in two real parties | 6 assertions, 0 failures (`icons2.log`) |

Total: 149 assertions. Actual-bout and final icon runners recorded process exit 0. Earlier assertion runners completed, but their process exit codes were not captured; no claim of recorded exit 0 for those runs.

Normal-stat victories occurred at game times 13.5333s (2v1) and 26.9083s (3v2). Endurance checks alone use test-only HP to observe repeated attacks and one naturally charged general skill; those overrides do not exist in product code. They verify front-line incoming targets, a 2SP debit, one general hit, return to the casting feet, taunt precedence, dead-front retargeting and solo fallback. Final diagonal displacement was approximately 119–121 logical pixels rearward and 98–99 sideways. Projectile-ray clearance from front body centers exceeded 73 logical pixels in these fixtures.

Final visible captures are `captures/roles-han.png` and `captures/roles-saebom.png`; the latter displays Saebom/Gahui/Bau with distinct ranged/healer/shaman badges. Battle captures include `two-han-fight-720.png` and `three-two-fight-720.png`.

## Limits and retained diagnostics

This is source-level Windows Godot internal gameplay verification, not an Android packed build or physical Fold check. Physical cover/unfolded touch, device heat and audio timing were not evaluated. Existing CanvasItem/ObjectDB cleanup warnings remain in the logs; no script/shader errors occurred in final runs. Preliminary review/icon fixtures had harness errors (RefCounted access and zero-delta preparation frames); corrected reruns are identified above, and the earlier logs remain available. No broad all-game or performance conclusion is implied.
