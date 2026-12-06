# Startup logo 0.379.435

- Native static splash: existing approved transparent logo enlarged exactly 3×, 400×198 → 1200×594, on black. Original remains available. Native splash cannot animate; the new static splash requires the new APK.
- During the existing title update check, the same centered artwork uses the existing update-screen sequential 해·동·록 shine shader. No extra minimum wait, no new sound, no change to title video or update flow. Bounded on smaller windows; no cropping or background change.
- Runtime view uses physical-window-to-canvas scaling to match the native image size, and updates on resize. Existing compatible installs receive this runtime view without a mandatory reinstall.
- Android patch baseline remains **0.379.433**, with its existing reference pin/runtime/commit. This release is patch **0.379.435**, not a new baseline. The old 379 compatibility channel is retained. Settings APK-download links now point to the actual latest full installer 0.379.435 instead of the obsolete 379 fallback.

## Verification

Windows GPU review of the real main scene: 1280×720, 1280×966 and 1560×720; centered, fully visible, native image dimensions exactly 3×, same update shader advances, opening paused during check and resumes immediately afterward. Current APK link and immutable 433 channel assertions pass. Capture uses an isolated test profile and holds only the update-check state for recording; no network delay added to production.

Review/logs: `E:/RoxHistory/Renders/Launch-Logo-435`, `E:/RoxHistory/Scratch/Launch-Logo-435`. Physical Android splash and Fold remain unverified. Existing test-process ObjectDB teardown warning is not a gameplay pass claim. Build, published-file and signed-channel checks are recorded separately in `build/deployment-0.379.435.json`.
