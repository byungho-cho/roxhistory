# Circular combat HUD 0.452.453

Scope: right-side portraits and skill controls, including the direct parry fixture. Public full baseline stays **0.452.452**. Android only.

## Design references

- Combat: https://www.figma.com/design/zkbflw9fCdAlWbphhw5pSS?node-id=5329-943
- Charge states: https://www.figma.com/design/zkbflw9fCdAlWbphhw5pSS?node-id=5363-883
- Circular hit regions: https://www.figma.com/design/zkbflw9fCdAlWbphhw5pSS?node-id=5375-883

The approved native coordinates/crops are retained, with the user-requested 1.5x overall enlargement: right panel scale .5 -> .75. Right edge remains anchored to the existing safe area; row pitch grows proportionally. The visible lower orb is included in column centering. The parry fixture now uses the same shared row dimensions instead of a fixed 85-pixel pitch.

Existing inner-portrait and normal-ready SVGs were verified equal to the design geometry/style and reused. Updated exact assets are in assets/ui/d0097/figma-final; the ultimate-ready SVG differed and was replaced with the returned design asset. Native radial gradient stops match .64/.60/.59 for portrait/normal/ultimate. Colored surfaces and .93-opacity rims remain unchanged while only icon art dims to .30 before readiness. Name chips use Noto Sans KR Bold 700 and the approved text color. The story Uram icon override now uses the same approved HUD asset; locked/dormant story skills no longer hide the portrait background. Existing two-second ready-rim opacity tracks already match the six Figma motion nodes and remain intact.

## Verification

- Existing circular touch suite: 272 checks, zero failures. Includes centers, edges, square corners, skill gaps, adjacent heroes, canceled touches, rapid taps, disabled/locked skills and all four charge states, at four rendering scales.
- Live three-hero battle: 1.5x panel scale, no overlap of adjacent visible rows or the two skill input circles, at 1600x720 and 1280x966. Captures: E:/RoxHistory/Renders/Hud453/battle-1600x720.png and battle-1280x966.png.
- Parry fixture/style regression: 23 checks, zero failures, including direct entry, 61+ seconds, restart and return. Test shutdown reports CanvasItem/ObjectDB cleanup warnings and one resource still in use at exit after the named-font override; no gameplay script errors or input failures occur. This shutdown cleanup diagnostic is not claimed as passing.
- These are internal GPU checks; physical Fold testing was not requested.

No changes to model/motion, combat/SP costs, damage, camera, stage rules or other screen layouts. The separately requested old-model sound-style switch is recorded only in pending-ui-after-0.452.452.txt and is not implemented in this patch.
