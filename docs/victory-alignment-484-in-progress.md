> Historical provisional record. Superseded by [result-hud-followup-484.md](result-hud-followup-484.md) after the user supplied SVGs and added defeat/ultimate scope.

# Victory alignment and centered field information — in progress

2026-12-11 (Asia/Seoul). User requested the approved Figma `4602:904` victory screen be implemented independently of earlier combat fixes, then added the centered battlefield-information placement shown in their screenshot.

**Not built or distributed.** Android remains0.470.483 and Windows0.470.482. Candidate484 is reserved. The user confirmed that separated title/brush assets will be supplied and instructed independent work to continue. Do not publish this branch as an exact design match before those assets are integrated and revalidated.

## Completed independent changes

- Victory-only layout branch: Han viewport-relative scale/foot anchor, result axis, CTA sizes/positions and typography, centered stars and increased reward gap. Existing media is retained at its original aspect ratio.
- Actual reward amount remains dynamic. Reused the existing meat PNG after confirming its SHA256 matches the native Figma reward image exactly. The native reward overlay specifies Noto Sans KR wght600,43px in its1920×1080 frame, cream text, solid `#4f2f14` chip; adapted using existing project font/assets.
- Background-only dim with a restrained warm pool behind Han; actor/UI are drawn afterward. Existing fireworks timing, audio, shape and topmost z4000 are unchanged. No payout or navigation implementation changes.
- Battlefield information stays625×264 design units, centered horizontally and at40% of the actual viewport height (the open middle region in the supplied screenshot). Converted through the current page transform, preserving panel contents, selection effects, entry delay and downward tween. No global margins/header/footer changes.
- Defeat retains its original layout/font/material branch. Verified pixel-identical before/after for the tested1280×720 defeat over the same frozen field.

## Required remaining assets and final review

The latest Figma frame has a flattened4:3 screen image plus a native dynamic-reward overlay. The flattened image is **reference-only**, never a game asset. The current victory label and brush remain deliberately unchanged placeholders, including their previous glyph shape; they have not been called fixed. The user will provide the exact separated title/brush asset or font source. Recheck title proportions/brush texture and any accompanying typography guidance after delivery, then perform final same-ratio comparison and normal Android patch publication.

Figma inspection used `figma-design-to-code` and read-only `figma-use`. No Figma writes or shared-handoff copies. Temporary Figma asset URLs are absent from game code.

## Verification evidence

Root `build/qa-victory484` contains:

- `before-first.png`, `before-replay.png`: original actual result factory captures.
- `game-first.png`, `game-replay.png`: updated actual result captures at1445×1089; title and brush are still placeholders.
- `compare-first-pending-art.png`, `compare-replay-pending-art.png`: full game viewport and final Figma screenshot side-by-side, same size. Removed only the Figma frame's black side margins (`x243,width1434` in1920×1080), not game imagery. Explicit pending-art labels are outside both captures.
- Selection captures at1445×1089 and1280×720, including rapid1→8→10 replacement.
- `checks.log`:50 assertions passed, process exit0. Actual result factory first/repeat flags, payout+20 and no duplicate payout; real touch activation of Next/Select buttons; star/reward gap; reward typography; actor aspect; fireworks z; centered panel/resizing/last selection; defeat geometry/pixels unchanged.
- Capture fixtures use a controlled QA victory outcome with the real result/reward factory. They do not claim a new full combat-playthrough or Fold hardware validation. Initial data uses isolated APPDATA test profiles. Existing CanvasItem/ObjectDB shutdown warnings remain recorded.
- `geometry.json`, `comparison-status.json`, original Figma reference/screenshot and isolated original-result script (taken from pre-change Git HEAD) preserve comparison evidence. Old title/brush are visibly unresolved; this is not a final all-assets-match pass.

The source version and baseline have intentionally not been changed during this incomplete stage. No new APK/EXE/PCK publication.
