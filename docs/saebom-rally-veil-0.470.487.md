# Saebom rally veil and Han entry — 0.470.487

Approved handoff: `E:/shared-handoff/dev/00125-202612110748-새봄_강화_금빛장막`, local source `0a4267f5974039a7dfb761263d632071c9ad59a3`. Cherry-picked as62444610 without replacing the whole battle source or scene. The supplied shader and veil controller are unchanged. No new generated art, native installer or handoff copies.

## Applied

- One party opening at the existing actual rally application, individual transparent golden veils for active living recipients. Veils track actor feet/head projection and actual existing rally timer; no independent hold duration. Simulation-driven shimmer freezes during pause. Existing effects-off/low detail settings respected; expiry/death/result clears the corresponding surfaces. The party opening lasts1.55s; actual buff duration/range/value are untouched.
- Existing Saebom ultimate motion/wings/sound/head fist markers and HUD remain. Head cast icon roundification is excluded.
- During real replay verification a pre-existing `_ranged_impact_anchor` null-skeleton error was reproduced with replacement models. Use their existing live campaign/world chest projection when the legacy skeleton is absent, with the existing fallback for unavailable rigs. Old skeleton behavior, damage/timing and recipient calculations remain unchanged. Initial failure logs are retained with `before-anchor-fix` suffix; final runs contain no such script errors.
- Includes the previously verified local Han level-up automatic entry fix bc107313: screen entry, roster, arrows and committed horizontal swipe play the approved one-shot action then return to idle. Direct tap, gesture thresholds and panorama/foreground motion retained. See `han-levelup-entry-followup.md` for the original investigation.

## Verification

Root QA: `D:/workspace/roxhistory/build/qa-saebom-veil487`; prior Han entry QA in `build/qa-levelup-entry487`.

- Supplied veil lifecycle11 assertions passed.
- Actual1-4 first-story battle5 assertions passed: actual grant, party opening, persistence beyond opening, recipient matching and final expiry, with captures.
- Actual1-4 replay manual HUD3SP cast at1× and2×:28 assertions each, at1280×720 and1280×966. Controlled HP extensions keep the scenario alive for expiry testing; no gameplay source values changed. Verified three living recipients, actual unchanged5s buff, pause/resume clock and shimmer, moving-hero tracking, one recipient death, real timer expiry and resource release on leaving battle. These are real scene/HUD paths with test-state setup, not a claim of a naturally played full stage.
- Han entry33 assertions passed in the prior local investigation and will be checked in the cumulative package.
- Existing village physics-space initialization and CanvasItem/ObjectDB teardown diagnostics remain separately recorded. Do not describe the engine as warning-free.

Physical Fold cover/unfold, device overdraw/readability, audio and performance are not verified. Internal captures at the corresponding ratios show transparent shells and readable actors/HUD; this is not a hardware claim. Legacy non-story production path is integrated and statically compared to the supplied patch, but full legacy battle playback remains unverified as recorded by the handoff. Public Android baseline470, Windows484/full474/immutable444 channels are preserved. Android compatible PCK only; no Windows publication requested in this scope.

## Packed checks and publication

Published Android0.470.487 from source `48c24bdd8192414d2cb55f48440532a5bb63585d` to the three immutable Android436/433/379 channels with486→487 difference updates. Native436 actual cumulative package: lifecycle11, first-story5, replay manual28 at1× +28 at2×, Han entry33;105 assertions. Legacy433 and379 each lifecycle11 +manual28;39 assertions each. Final nine processes exited0 and all183 packed assertions passed. Existing combat regression195 assertions passed in source, without any script/shader errors.

An initial433 manual run passed all28 assertions then exited with a Windows access violation after the normal user quit/cleanup; its full logs remain `packed-433-manual-1x-shutdown-av.*`. An unchanged-artifact rerun passed28 and exited0. This initial exit failure is not described as a passing process or silently removed. Existing physics-space, ETC2-to-RGBA on this Windows GPU and renderer/ObjectDB cleanup diagnostics remain; physical Android shutdown/performance is not measured here.

GitHub public source, assets/digests/sizes and downloaded catalogs verified. Signed catalog/policy runtime16 assertions and final difference reconstruction3 assertions passed. All six scoped compiled rally/entry/projection payloads/shader match the tested packages on every channel. Native436 whole pack matches the tested pack;433/379 differ only in the previously documented unrelated Han viewer compiler representation. No full-pack byte-identity claim for those two channels.

Signed policy remains compatible-PCK-only; existing clients do not need APK replacement. Android full470, Windows0.470.484/full474 and immutable444 baseline remain unchanged. No APK/EXE or handoff copies created.487 is not a tenth-version cleanup. Public report: root `build/postpublish-verification-0.470.487.json`. Fold hardware and overlapping-shell readability on hardware remain unverified under the user's internal-verification release instruction.

