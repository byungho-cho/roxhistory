# Android 0.499.499 — village first-pass optimization, source cleanup and HUD00131

Status: implementation/internal verification; full Android build/publication requested by user. Windows is not included. Latest public Android remains498 until publication is verified. No automatic handoff copies.

## Scope

- Main loads hunting selection and level-up screen scripts at screen entry. Formation labels moved to a lightweight resource-free table; formation preview loads the same approved level-up media when actually opened. Result-level-up shortcut uses the same lazy screen path. Current hunting background resource preparation remains enabled and current-party/stage logic is retained.
- Unchanged-position autosave avoids another disk transaction/whole-village `changed` broadcast. Actual moved positions continue to persist.
- Removed198 tracked unused files,36,882,124source bytes, including replaced level-up media, obsolete portrait/HUD assets, retired hit/countdown scripts and unused shaders. Exact hashes in `runtime-cleanup-499-deletions.json`. Licenses/provenance, official releases, original design handoffs and required motion donors remain. Dynamic disabled hunting-button PNGs were restored after initial runtime checking exposed the static-audit omission. No known resource error may be accepted for publication.
- UI00131: main footer1.3× at shared right/bottom anchor, matched left mission/reward visible heights, per-icon adjustments, resource rail−28design px, GPS+10design px; map1.1× centred with upward offset5% of original button height. Settings stays fixed.
- Selection: blue single-row stones follow the actual foundation alpha contour without covering its interior; building translates upward5world units then returns within0.23s without scaling. Surrounding soft dim, existing action anchors/spacing and costs remain. White upgrade label/darker yellow upper arrow; exact B WAV replaces old selection cue once. Selected upgrade sign/hit suppressed; eligibility rechecked on close with0.4s fade and input held until restored.
- Resident sheets/models/animations are byte-preserved; HQ preview is excluded. Native transport/signing compatibility contracts remain436/433/379; displayed full Android baseline becomes499. Full Windows remains474 and public Windows494 is unchanged.
- Unconfirmed Han mist010/edge-dissolve review is preserved separately and must not enter this release; retain public498 Han effect source for the release tree.

## Preliminary verification

External QA: `D:/workspace/roxhistory/build/qa-village499`. Targeted review38assertions initially passed but found a missing disabled-button resource in the error log; that run was rejected and the two live PNGs plus import sidecars restored. Final verification/build/publication evidence will be appended; do not equate preliminary assertions with a passing artifact.

PC texture-monitor initial source comparison: about128MiB lower before hunting prefetch, about65MiB lower after prefetch, with unchanged resident sheets. These are renderer counters on desktop ANGLE, not physical Android PSS/thermal/GPU performance. Full APK measurement pending. The intentional appearance changes require captured visual inspection as well as geometry/input checks.
