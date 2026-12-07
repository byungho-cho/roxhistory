# Published 0.379.437 launch diagnosis

Requested 2026-12-07: investigate the village exit dialog's Start screen destination and the long paper-only period at application startup before choosing a fix. No additional runtime change or release is part of this diagnosis.

Reproduction uses the published signed 437 PCK mounted on the exact native 436 APK reference, isolated test profiles, Godot 4.5.1, PC headless rendering at fixed 60fps. Original profile fixtures that skipped `enter_game` were invalid and discarded; the final reproduction enters through the real `enter_game(false)` path and has no script errors.

## Return to Start screen

The real `_go_to_title_from_village` saves position and calls `show_screen("title")`. `title_screen` preserves `opening_seen_finished`, so `opening_finished` is true. `advance_opening` immediately permits `start_or_continue` once the update check is resolved. The reproduced sequence is `play → title (finished=true) → play` within the next five seconds of simulated frames, without a new user start action. The user's observed bounce is confirmed, not an intended stable start screen. A prospective fix should distinguish an explicit return to the title from a normal automatic initial launch, display a fixed title and require the existing Start prompt before resuming the saved village; do not replay lettering or reset saves.

## Paper-only startup delay

PC timing from a fresh process with the published pack:

| Operation | Measured time |
| --- | ---: |
| Native autoload ready / diagnostic initialized | 109ms since process start |
| Mount 437 compatible pack | 1.4ms |
| Main scene plus script/resource dependencies | 5001.4ms |
| Instantiate main | 0.13ms |
| Main ready and opening video start | 113.5ms |
| Opening stream loaded by itself in a separate process | 0.10ms |
| Battle-screen script/dependencies loaded by themselves in a separate process | 4073.8ms |

The opening is the existing 35.85-second video, not dynamically drawn calligraphy. Before its playback, the synchronous main script dependency graph has already loaded the battle screen, Saebom's battle model and codex. `deer_hunt_screen.gd` has 83 direct preload declarations. The long initial blank-paper period is therefore substantially attributable to eager unrelated resource loading on this PC, rather than unavoidable lettering generation. These individual measurements use separate processes and are indicative, not additive or an Android timing claim; filesystem caches were not flushed. Video decode/GPU costs and physical Fold startup time have not been measured. Some native initialization and verified cached-patch hashing are necessary and must not be bypassed.

Possible next implementation: render a lightweight title before loading the main village/combat dependencies; defer combat/codex assets to their entry points or use the existing threaded preload system. Preserve single calligraphy playback and the established update-check gate. A loader handoff needs regression checks so the title is not restarted and no first-touch action is lost.

Evidence: `E:/RoxHistory/Scratch/Launch-Diagnosis-438/published437.log`, `video-only.log`, `battle-only.log`, reproduction scripts in the same folder. ADB has no connected device. The independent stage-information retouch remains in progress pending its two original ZIPs; nothing in that pending retouch was included in these published-pack measurements.
