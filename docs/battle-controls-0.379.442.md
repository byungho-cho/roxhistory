# Battle controls and deployment — 0.379.442

Baseline: 0.379.441. Android only. No handoff copies without a user sharing request.

Changes:
- Hide all deployment level tags synchronously when combat entry begins, before creating the squad HP bars. Existing formation positions, models, HP and level values are unchanged.
- AUTO invokes the same paid request and contact paths as manual HUD input. The live squad checks allowed casts, life, SP, control locks and parry availability; ordinary attacks continue automatically. Turning AUTO off stops new automatic requests without cancelling an already accepted cast. The legacy simulation does not also schedule its older low-cost auto skills when the production screen owns requests.
- A real touch button wraps the existing speed art. 1X/2X is visible and accessible. Speed scales only this encounter's clock and deterministic substeps, including movement, poses, skills, SP and countdown; Engine.time_scale and village/network clocks remain untouched. AUTO and speed are independent. Cancel/pause clears held speed-button touches.
- Quick deployment fills selected but unplaced allies first, then eligible candidates when the candidate pool has at least five heroes. Valid manual positions remain unchanged. The provisional cap is five, reduced by encounter party_limit or the first-tutorial solo rule. First-chapter recruitment eligibility remains unchanged, so the current actual replay has three heroes; five-candidate/cap scenarios are tested at the policy boundary, not represented as a five-hero gameplay test. Quick deployment fills only and waits for Start Battle. Explicit saved unplaced slots are retained until placed.

Verification:
- 53 end-to-end/policy assertions, including first Lv1 solo manual-skills win and 1-4-cleared three-hero 1-1 replay through victory, plus an AUTO-only win for all three deployed heroes. Tests use actual viewport touch dispatch for AUTO/2X/quick deployment; preparation entrance finishes through its real arrival method.
- At equal game time, movement positions, attack damage/HP and SP match at both speeds. Deterministic 10 seconds advances using 600 normal or 300 doubled 1/60-second wall ticks. This is internal clock verification, not physical Fold timing.
- Follow-up87 and update-screen recovery18 regressions pass. Existing ObjectDB/resource teardown warnings and unavailable PC audio output are not reported as fixed; sound timing was not listened to on a physical device.
- GPU capture/inspection at 1280x966 and 1280x720, preparation/transition/battle/result; actual physical Fold not requested and not verified.

Evidence: E:/RoxHistory/Scratch/Battle-Controls-442 and E:/RoxHistory/Renders/Battle-Controls-442. Native cached-PCK, reconstructed delta and public signature/hash checks are recorded in build/qa-0.379.442.json and deployment-0.379.442.json after validation.

