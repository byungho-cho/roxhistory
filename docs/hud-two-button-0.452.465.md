# Android review 0.452.465 — approved two-button battle HUD

Source: E:/shared-handoff/dev/00114-202612091242-전투HUD_5인_완충VFX_확정/00_개발_지시문.md and VFX_색상과_타이밍.json. Inspected Figma 5462:1182 design context, screenshot and motion context. The subsequently supplied 해동록_전투HUD_5인_개발전달.zip supplied both comparison MP4s and the SVG renderer. Its complete SHA256 manifest, 15 PNGs and JSON were verified. Frames from both MP4s and the renderer geometry were compared. Explicit current JSON takes precedence over older hidden two-second opacity tracks still reported by Figma.

## Implementation

- Shared HUD reused. Exact 15 transparent PNGs, individually mapped and unmodified. Han hit/death and Saebom close-knife overrides preserved, including the current inactive silhouette.
- Figma art geometry: portrait 118, ultimate 86 at (-65.64,-17.22), normal 58 at (-31.18,70.78). Original enlarged skill hit discs 106.05/70.5 retained, with only conflicting sections excluded. Portrait's full visible circle is tappable. Artwork's vertical 2px gap is not a hit-spacing rule.
- Hide 1SP/old three-orb decoration; internal initial SP unchanged. Initially closed aperture, subsequently actual SP normalized from initial/remaining balance to the unchanged threshold. No new charge clock, SP cost, damage or parry rule.
- Background -> clipped interior -> transparent art -> tapered rim -> labels. Same readiness clock, .76rad interior lag, 4.19rad/s opposed heads with second at .82 intensity, .11s flash peak, reducing steady afterglow by 24% (to .76) at .25-.65s. Han all-blue palette. Uram ultimate only: .14R-.98R wave in .72s, 1.46s repeat, secondary +.25s / .42 strength, .31 applies only to the old haze, with the full shield wave retained. Shield art is scaled to .83 inside its existing clip, independently of the unchanged enlarged hit region. No parry timing cue.
- Pause freezes all VFX. Consumption, incapacity, KO and end clear ready light. 3SP does not replay 2SP flash; resetting a charged HUD does not inherit a transient. No video playback, bright-dot decorations, input-capturing effects or character changes.

## Verification and remaining review

140 state/geometry checks; 840 real Godot input dispatch checks (five heroes, three adjacent rows, desktop 1280x720 and 1280x966); existing memo regression 120; existing parry rules 87 at 1X/2X; five real solo replay tests 50. Original asset hashes in build/qa-hud465/assets-verified.json. Existing full-world CanvasItem/ObjectDB shutdown warnings remain. Old gold-Han/countdown/pop/geometry assertions are superseded, not reported passing.

Physical Fold explicitly requested: adb devices and mDNS empty. Current wireless address requested. No physical taps, heat/performance or Fold video claimed. Desktop UI-state preview is separate from real-device verification.

Android review build only, using existing signing key and scripts/build-release.ps1 -AndroidOnly; installer in D:/workspace/roxhistory/build. Baseline 0.452.452 unchanged. Public Android stays 0.452.464 and Windows 0.452.462. No handoff duplicate or public release for this task.

Reference follow-up: ported the renderer's tapered, rippling ribbon geometry, gradient/gleam layers and per-circle phase offsets; matched the 0.08s rim onset. The centred charge aperture now includes its thin translucent outline. Interior ribbon phase uses the same clock and offset as the rim. These are procedural Godot effects; reference video/background pixels are never game resources.

The procedural rim caches its 59-sample colour ramp until palette changes; no per-frame colour-gradient allocations at each ribbon vertex.

The Uram inactive silhouette uses the identical fixed .83 artwork rectangle as the active shield; only its aperture changes during charging.
