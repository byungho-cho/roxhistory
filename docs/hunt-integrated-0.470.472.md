# Hunting battle integration — 0.470.472

Android only. Full APK baseline stays **0.470.470**, native versionCode **473**. Existing Android transport identifiers and signing material remain unchanged. Windows exporter metadata and public Windows channels are untouched. User subsequently authorized ordinary Android publication after internal verification, waived physical Fold testing, and chose to connect only already-defined chain states.

Sources: local handoff `00117-202612092050-사냥전투_HUD_연계_카메라_통합패치`, Figma 03-F `5526:1504`, 03-G `5537:1529`, opening/camera `5513:1504` / `5516:1504`, loading option 2 `5507:1487`; approved 00116 icons/backgrounds and 00117 V3 portraits. The subsequent charging clarification supersedes the original off-state treatment.

## Implemented

- Right/bottom 48 reference pixels, horizontal 1–3 heroes, 144/60/99 reference-pixel portrait/3SP/2SP circles, 8px circle gaps and 30px group gaps. Existing Uram → Saebom → Han display order never reorders combat actor arrays or callbacks. Single/two-hero parties remain right anchored.
- Lower large button emits only 2SP. Upper small button and portrait emit only 3SP; backend cost checks remain authoritative. Circle hit areas have empty separating gaps. Crossing/out-and-back drags do not cast. First-combat tutorial text and arrow now point to the lower 2SP button.
- Ten approved transparent PNGs are fitted whole without extra shrinking, over the supplied character gradients at their authored 80% opacity. Closed portions are black with original-colour icon alpha 25%; the growing aperture reveals only original-colour art at 100%. Its white 2px/50% outline disappears at completion. One existing pop, rim tails and internal aurora follow; foreground icon geometry stays fixed. Uram's internal shield wave remains distinct. Portrait and upper 3SP readiness share clocks and colours; lower 2SP readiness is separate.
- Fifteen supplied V3 states are connected only to combat HUD portraits. No battle model, motion, effect timing, sound file, damage, SP cost/charge, parry window or roster ownership is replaced by this UI patch. Saebom's existing close-range icon fallback remains.
- Existing 00114 2SP/3SP ready sounds are connected with one cue per readiness edge; simultaneous edges prefer 3SP. Entry, pause/resume and unmute do not synthesize a new edge. Sounds use the existing Combat bus.
- Compact battle-only VS/power header, side mini portraits and front-layer timer; separate lock button to the left of settings. Preparation header retains its separate structure.
- Fixed world-space midpoint between preparation boards supplies first-approach lanes for equal and unequal team sizes. Rear allies use their existing run motion, nearer allies walk/wait; collision-aware steps are retained. After first arrival, existing AI, targeting and actual attack ranges resume. No HP/SP/timer is reset or granted for staging.
- Start from the actual prepared camera transform, smoothly return once to the fixed midpoint while preserving zoom/angle, then accept background panning without subsequent automatic pullback. HUD remains outside the world transform.
- Loading option 2 removes the box and global veil. Only a local radial shade (maximum alpha .30, zero at the edges), hourglass, title and animated gold activity band remain. Actual readiness still gates entry; there is no invented percentage or delay. Pixel verification follows the bar's actual transformed bounds.

## Deliberately held / asset observations

The current Chapter 1 squad and 1-5 laboratory have **no next-chain-actionable state**. With the user's explicit answer, those routes receive no invented chain timer, auto-cast or false success highlight. Only the existing legacy chain state after a confirmed block drives the next actionable actor's portrait/upper cue; its existing acceptance/cancellation/expiry rules remain unchanged.

The provided normal states are chest compositions, while hit/KO states are closer face compositions. Native five-character captures show that authored framing difference. The existing wound duration is retained, but each authored state is shown alone to avoid crossfading two differently positioned faces. They are not silently replaced with old art or fabricated crops. Source PNG bytes are preserved. Physical Fold touch/brightness/thermal review was waived by the user and is **not claimed**; cover/unfold aspect-ratio checks are desktop simulations.

## Verification

Evidence and captures are in `D:/workspace/roxhistory/build/qa-integrated472`. Source checks: HUD/loading 100; actual battle/camera/party 74 plus 70 unequal/equal opening cases; five-character live charging 50; original parry rules at 1X/2X 87; parry laboratory flow 10; saved setup/re-entry 30; resource preparation/party/failure/cancellation 49; fresh-profile first play 33. All pass after correcting intermediate findings. First 1-1 uses real touches and skills at 4/12/20 game seconds, wins with 25 HP, then retains resident/building/reward/stage unlock and learned controls after save reload.

The old HUD-465 fixture asserts the superseded portrait=2SP and 58/86 layout, so its old-layout assertions are not represented as passing. The already-documented D0089 artwork expectation is likewise not represented as passing. Existing test teardown CanvasItem/ObjectDB/resource-use warnings remain distinct from runtime script failures. Final APK/composed-patch and publication verification are recorded separately after packaging.
