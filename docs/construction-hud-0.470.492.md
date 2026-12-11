# Construction HUD00127 ·0.470.492

Scope: approved construction confirmation, work-in-progress and upgrade/demolition HUDs. Android patch only; native baseline470 and Windows491 remain unchanged. No installer or handoff copies.

- Reference: `E:/shared-handoff/dev/00127-202612112107-건설HUD_패치인계/개발-지시문.md`, supplied eight PNGs and three references/motion, Figma5924:2264 with detailed5967:128/129 and5955:128. Eight PNGs copied byte-exact; wood/stone and NotoSansKR700 reuse game resources. Reference full-screen images/video are not game assets.
- Curved wood/stone/ruby/sapphire arrangement and overlapping actual costs. Shortage retains owned/required, shortage badge and one-shot feedback; invalid terrain retains existing rejection. Decoration ignores input.
- Fixed-pixel upper hammer/countdown/cancel and wider gold progress bar reflect actual durable job clocks. Cancellation still uses existing confirmation,90% refund and duplicate protection. Gathering progress is unchanged.
- Supplied80%-alpha obsidian plate is not alpha-multiplied. Plate pop precedes icon landing and label; second action delayed28ms, completion243ms. Only art animates, not touch targets. Existing upgrade/demolition conditions/modal behavior and bottom construction submenu remain unchanged.
- Geometry is in screen space at1280/1025 of Figma reference coordinates. HUD positions follow actual rendered buildings/scaffolds, flip below at top edge and clamp to safe area above bottom menus. Cancel/check have distinct hit rectangles, progress cancel minimum44px.
- Figma soft-ellipse fill radii/opacities are implemented with an antialiased soft-distance shader plus localized backdrop blur. Godot's SVG importer omits Gaussian filters; Figma PNG export included an opaque backdrop. Those unsuitable intermediate exports are QA-only, not runtime resources.

Verification artifacts: root `build/qa-construction492`. Automated real-game tests cover1280×720,1280×966 and1600×720 with zoom0.65/1/1.5, native touch, actual spending/shortage/invalid placement, clock/fill/completion, refund/double refund, edge positioning, parallel job isolation and upgrade/demolition dialogs. Entrance capture samples the actual game Tween at60Hz, excluding screenshot-write time. Physical Fold and audio/thermal checks are not performed. Legacy tests expecting100% cancellation refunds or removed move buttons/world-scaled HUDs are obsolete and are not reported as passing.

Publication and final packed-test evidence are recorded after verification in root `build/postpublish-verification-0.470.492.json`.
