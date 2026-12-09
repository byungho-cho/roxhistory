# Selected character resource loading — 0.452.469

## Bottleneck and change

Exploratory cold desktop traces measured 8040 ms before and 4265 ms after splitting. These are desktop figures, not Fold timings. The guest actor script previously eagerly inherited both full Gahui/Bau source scripts and imported the laboratory stage, even for dormant guest slots. A dependency trace attributed 6958 ms to that graph. After splitting, the light adapter parsed in 44 ms; some shared dependencies then load elsewhere, so the adapter delta alone is not the whole-scene improvement.

The two source subclasses now have their own scripts with the exact same inherited behavior and empty ready override. Only a selected non-dormant guest constructs its source. The Gahui V3 adapter is also conditional. Floor projection uses the same three-line math without importing a laboratory scene graph. No models, poses, animations, effects, audio, damage, SP rules or recruitment rules are replaced.

The preparation manifest resolves the same owned/selected party as the picker and includes only its required source scripts. Picker confirmation uses the existing bounded asynchronous preparation gate; party changes are saved only after successful readiness. Cancellation/failure leaves the prior party and screen in place. Deployed cells, pan and zoom are restored by Main after rebuilding, so the coroutine is not owned by the disappearing old screen.

The selector already starts resource warming during its 2.56-second entrance animation. Skip remains available. Village idle warming, cache retention, memory pressure behavior, retry, pause/resume and watchdog remain intact. The loading indicator remains indeterminate.

## Verification

New real-scene integration: 49 checks, including a fresh first 1-1, no guest source imports on common entry, per-party manifest, cancellation/failure without saved-party mutation, Gahui/Bau solo and Han-less squad selection, preserved placement/camera, real battles and both existing SP costs/finite rig poses. Existing navigation/watchdog suite: 25/25; cache/memory suite: 10/10. Full-package resource validation and comparative installer timings are recorded separately in build QA records. Physical Fold validation is not claimed. Existing world-shutdown CanvasItem/ObjectDB warnings are not fixed by this change.
