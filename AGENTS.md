# RoxHistory development and releases

- Preserve existing local work, Git commit history, branches, tags, and release records.
- Unless the user explicitly scopes a task to debugging or local verification, complete the authorized development work through verification and GitHub distribution. Prefer the existing signed PCK update flow when compatible, and provide a new APK when the installed updater or native runtime requires it.
- Publish Android APKs only by default, regardless of day or time. Include Windows only when the user explicitly requests it. Do not schedule a release unless the user explicitly asks for a scheduled release.
- The only local distribution directory is the repository's `build/` directory (`D:\workspace\roxhistory\build` on MY-NUROX). Do not place distribution copies in other folders.
- Name the files exactly `Roxhistory_<version>.apk` and `Roxhistory_<version>.exe`. Do not append dates, machine names, or other suffixes.
- Build with `scripts/build-release.ps1` and publish with `scripts/publish-release.ps1`. Pass `-AndroidOnly` to both scripts for an Android-only release.
- Publishing a full APK for manual download must not require existing users to reinstall it. Publish the compatible signed PCK first, then use `scripts/publish-android-apk-channel.ps1 -Publish` for the patch-only policy. Use `-RequireNativeUpdate` only when a native runtime or installer change actually requires APK replacement.
- Leave existing installer files and release records in place. Do not automatically delete or prune previously published APK/EXE assets.
- Reuse the existing signing key. Never generate, replace, print, or commit signing keys/passwords. Keep signing material outside the repository. Do not treat a newly generated debug key as the previous distribution key.
- Report build success separately from gameplay verification. Do not describe known failing legacy regression tests as passing.
- Do not modify game functionality as part of environment or release maintenance.
- Do not assign hover tooltips to game buttons or button-like controls. Give icon-only controls an `accessibility_name`, and show any essential instructions in the interface.
