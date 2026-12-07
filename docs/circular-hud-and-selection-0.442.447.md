# Circular HUD and hunting selection — 0.442.447

Visual correction to 0.442.446. Android full-package baseline remains 442; immutable updater channels and existing signing material are unchanged. Windows remains compatible with its 0.442.444 native package.

## Approved references

- Hunting selection: Figma `zkbflw9fCdAlWbphhw5pSS`, `5329:842`.
- Circular portrait crop/layout: `5329:943`; charge states: `5363:883`.
- Original D0097 assets remain in use. Missing individual plates, settled boar, inner portrait rim, skill-ready rims and next-stage face highlights were downloaded from these nodes to `game/assets/ui/d0097/figma-final`. No full-screen reference capture is used as game art.

## Corrections

- Explicit circular alpha masks on skill gradient surfaces and art eliminate the rectangular panel corners. Main portraits retain the blue-gray radial background, black 4.5px rim, approved crop and original name chip. The thin inner rim and ready-state arcs use the actual Figma SVGs.
- Skill art alone has 30% opacity before readiness. Normal and ultimate rims follow the respective authored two-second opacity tracks; no travelling electric point, connection path or whole-icon flash. Normal remains lit when ultimate becomes ready.
- Reset is the bottom-left silver plate. Footer plates have native three-layer inset lettering with the approved bold sans font and wording. Disabled plates retain the existing baked disabled appearance and admission conditions.
- Rules and information panel use the same right inset. Header/footer reference positions extend to the edges on wide or tall ratios while the central stage/button layout retains its aspect ratio. The panel stays 625×264 design units.
- After the existing entrance finishes or is skipped, the boar uses the approved settled artwork. Existing entrance, campfire/audio, stage selection, progression and actual enemy catalog data remain authoritative.
- The next ordinary stone uses the three original face highlights and their shared eight-second timeline rather than a generic scanning line.

## Validation

Internal checks use isolated test profiles; no physical Fold verification is claimed. Tests cover circular input centers/edges/gaps, cancelled drags, adjacent heroes, disabled/locked skills, SP readiness, gameplay AUTO/2X/quick deployment, stage information/rapid selection, and existing first-view controls. GPU image checks verify transparent former square corners, unchanged icon center during rim animation, and 1/2/3SP rim visibility. Rendered comparisons cover the 16:9 reference and wide/tall handset ratios. Headless full-app tests retain an existing ObjectDB shutdown warning; this is not a memory-leak certification or complete campaign playthrough.

QA images/logs: `E:/RoxHistory/Renders/Circular-HUD-447` and `E:/RoxHistory/Scratch/Circular-HUD-447`. Release artifacts remain exclusively in the repository-root `build/` distribution directory. No handoff copies are requested.
