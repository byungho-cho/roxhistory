# Han level-up automatic action follow-up — released with Android0.470.487

User video: `화면 녹화 중 2026-12-11 065503.mp4`, 11.4s/30fps. Entry/return shows Han's approved idle, while direct tap shows the approved action. The attached recording shows the earlier wooden UI; the same Han-specific playback exception remained in current0.470.486 source.

Cause: `make_hero_motion()` passed `selected != 0` as the action flag. Han index0 therefore started idle on screen entry, roster changes, arrows and committed carousel swipes. Direct tap called `play_hero_motion(true)`, explaining why only touch worked. This is an explicit branch, not an interrupted action or missing media.

Fix: start the approved one-shot action for every newly created hero scene, including Han, with the existing automatic voice/visibility gating. Existing finished signal returns to idle. No changes to media, speed, touch/scroll thresholds, panorama/foreground transforms, costs, ownership, other hero actions or Uram2D idle behavior.

Internal real UI test `game/tests/han_entry_action.gd`:33 assertions passed, normal user quit exit0. Actual screen entry, native roster taps, both arrow buttons, committed horizontal screen drag back to Han, direct touch and1280×966 reentry verified. Each route shows advancing decoded action, finishes once into idle and does not repeatedly restart; independent background/foreground drag retained. Root QA directory `D:/workspace/roxhistory/build/qa-levelup-entry487` contains logs, stills and user-video contact sheet. The directory/test marker487 is a candidate QA identifier, not a published app version.

Existing village physics-space initialization and ObjectDB teardown diagnostics remain separately logged. No Android/Fold hardware verification. The initial investigation was local only. This fix was subsequently included in the user-approved Android0.470.487 rally patch; the actual native436 cumulative pack passed all33 entry assertions with normal exit0. Windows remains0.470.484 and full-package baselines are unchanged.
