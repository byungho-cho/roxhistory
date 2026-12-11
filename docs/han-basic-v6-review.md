Published in combined Android0.470.495 on2026-12-12; the internal review and historical hold below describe the pre-release stage. See combined-combat-0.470.495.md.

# Han basic v6 option 2 — internal review, deployment held

Source handoff: `E:/shared-handoff/design/00127-202612120646-한결_평타v6_1차패치_인계/01_개발_패치_지시문.md`.

Only Han's existing basic attack presentation is replaced. Design00125 Han/deer materials and models, Han general/ultimate/blue spirit and audio files, and all approved Saebom presentation stay unchanged. No later v8/v9/v10/v11/v13 trial was imported. Town, level-up, results and other heroes were not edited. Earlier rear-support/type-icon changes are still pending in the local branch.

The new component uses fixed option2 and delay0.23. It samples after the squad's existing base grip/pose, before the existing V3 final retarget, and owns caster-local history and cue flags. The authored reverse mapping already contains the second-cut relative0.7 timing; no extra global0.7 multiplier was added. The original reference shaders are byte-identical. Motion and clear inner stroke lead the delayed broad sheet/mist/ground. Both delayed sheets and mist use only samples available at the delayed simulation time, so a future completed arc is not shown early.

The existing single first-contact HP event, total basic damage, SP, contact clock, action duration, rest interval and range remain untouched. The second visual contact emits one existing approved basic WAV cue; it never calls damage. The old basic trail, outgoing contact sweep/mark and authored flash/audio path are suppressed to avoid duplicate rendering/cues. Incoming hits and general/ultimate paths retain their existing behavior. Reduced quality retains the inner line while suppressing broad mist/ground; OFF suppresses the new visual layers. Ground remnants use battle simulation time and freeze when paused; interruption/death clears owned histories and objects.

## Evidence

Root QA: `D:/workspace/roxhistory/build/qa-han-basic-v6`.

- All18 supplied manifest files matched their SHA256 records (`source-verification.json`); both runtime shaders match their reference files.
- Final1x (`final1x.log`):84 assertions,0 failures, recorded exit0.
- Final2x (`review2x.log`):84 assertions,0 failures, recorded exit0.
- Final full-frame movie (`movie-final.log`):56 assertions,0 failures,exit0;769 frames/30fps,25.6333s.
- In-battle speed switching (`switch2.log`):24 assertions,0 failures,exit0;three1x/2x transitions, pause after switching, unique cue cycles and eventual expiry of every remnant.
- These run actual Han and Saebom versus one flower deer, through preparation, approach, at least3 basic hits, manual2SP general, manual3SP ultimate and idle return. QA-only endurance HP permits the whole sequence; no endurance override was copied to product.
- Checks cover two visual passes, one basic cue per completed set at second contact, unchanged basic HP amounts, unchanged2SP/3SP costs, repeated rendering without bone accumulation or HP/SP/clock mutation, pause, quality reduction/OFF, interruption/death cleanup, and the approved Saebom final single hit/landing veil/expiration.
- Initial integration smoke (`review.log`):76 assertions,0 failures,exit0 before the caster-index/legacy-flash cleanup. It is not substituted for the final checks above.

The final full-set recording is `han-v6-fullset-final.avi` (source) and `Han-Basic-v6-Option2-FullSet.mp4` (viewing copy). The earlier `han-v6-fullset.avi`/`han-v6-review.mp4` is preliminary and accelerates preparation-transition sampling; the final recording renders every transition frame. This is existing-game playback with test-only endurance HP and scheduled manual skill inputs, not a static rendering or replacement design clip.

## Limits

No Android package was built and no physical Fold check was performed. Desktop source-level verification does not establish Android performance. Existing CanvasItem/ObjectDB exit cleanup warnings remain; the first preliminary run also fell back from unavailable WASAPI to Dummy. The first speed-switch fixture attempt (`switch.err`) had mixed-indentation in the QA script and loaded no test; its misleading engine exit0 is not a passing check. The corrected `switch2` run above passed. Later checks explicitly use Dummy; cue emission/timing and unchanged WAV assets were checked, not device-speaker audio. The handoff's known hand/shoulder structural awkwardness is not claimed fixed; no unapproved pose/mesh trials were used to hide it.

Deployment stays held for a later combined instruction. Public Android and Windows remain0.470.494. No version bump, APK/EXE/PCK, upload, release tag or handoff-folder copy was made.
