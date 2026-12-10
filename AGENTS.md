# RoxHistory development and releases

- Android **0.470.481** patch-only update distributed on 2026-12-10. Source `1f77f66d8c9142b43fd9bd92fdeead1a14de9e16`; full APK baseline470 and Windows474 unchanged. Combat entry caption/first1-1 cell4/reset, smooth center+default zoom with shared world transform, confirmed late backend warmup, coupled exit slider and native-touch cancel, and KO-only portrait feedback. Final436 pack717 checks, final433/379 follow-up52 each, signatures16 and delta reconstructions3 passed. Fold physical/recording on-off/audio listening remain unverified; existing shutdown leak warnings remain. No installers or E handoff copies. See `docs/combat-device-followup-0.470.481.md` and root `build/qa-combat481`. This supersedes older latest-version statuses below.


- Android **0.470.480** patch-only update was distributed on 2026-12-10 through all three existing signed PCK channels and no-reinstall policy. Source `6d31d57aa233c49016b7de1ea55d0b05665b1a04`; full APK baseline **0.470.470**, Windows **0.470.474** unchanged. No APK/EXE built. Final published pack:665 checks passed; signed catalogs/policy16 and delta reconstructions3 passed. Fold physical/audio/thermal checks not performed; existing shutdown warnings and separate title-art limitations remain documented. See `docs/result-followup-0.470.480.md` and root `build/qa-followup480/검수결과.md`. This supersedes older latest-version statuses below.

- Every-tenth-version D: cleanup for **480** is complete once:166.26→168.78GiB free,2.53GiB (2,713,866,240bytes) recovered. Only11 hash-verified duplicate temporary APK extractions/roundtrip QA packs removed; originals/installers/baseline and rollback packs/keys/saves/logs retained. Recovery sources and before/after values are in root `build/qa-followup480/cleanup-result.json`. Do not repeat the480 cleanup.

- User release policy (2026-12-10): ordinary changes are **patch-only**. Do not build or publish standalone APK/EXE installers unless the user explicitly requests them or a full-baseline package. Android remains the default platform; include Windows patches only when requested. The game is in development: refer to the latest distributed build or review build, not a separate production environment.

- Android **0.470.479** is now distributed through all three existing signed PCK channels and the patch-only policy, with no forced reinstall. Latest478 clients receive approximately2MB deltas. Source `bb7bdab3303d4882f9577a6eaa7358df2d4a1924` differs from the earlier479 APK only in records. Baseline stays470, Windows474. The review-only status in the following historical record is superseded by this patch distribution. See `docs/result-battle-review-0.470.479.md` and root `build/qa-result479`.

- Android **0.470.479 review APK only** was published on 2026-12-10 at `review-v0.470.479-7887d6a` for00121 results/battlefield/HUD. Source `7887d6a56b6009d2da25b8200559aa1235a30614`;539 internal checks passed on final APK resources,3,886 payloads exact. This is NOT a live PCK/native-policy update: production Android stays **0.470.478**, full baseline **0.470.470**, Windows **0.470.474**. Physical Fold not tested; shutdown warnings and held gacha/new art/undefined chain paths are documented in `docs/result-battle-review-0.470.479.md` and root `build/qa-result479/검수결과.md`.

- Android **0.470.478** was published on 2026-12-10 with the final00120 battlefield-selection and combat controls, portrait state art, monotonic3s cancelable exit, and event-driven3SP landing/enlargement. Only lock retains a circular base; the comparison switch/input/policy is removed in every build. Character-specific Figma cast bursts and existing skill gradients are included. Full APK baseline remains **0.470.470**, versionCode **479**; all three Android signed PCK channels and patch-only policy are updated without forced reinstall. Windows remains **0.470.474**. FinalAPK and436-reference+PCK each pass195 UI/input and136 opening checks, public signatures/policy16 and deltas3. Fold physical testing was not performed; known shutdown cleanup warnings remain. See `docs/combat-final-0.470.478.md` and root `build/qa-final478`. Initial477 cumulative packs and localAPK are preserved, superseded by478. This latest record supersedes older release-status bullets below.

- Version convention (explicit user correction, 2026-12-07): `0.<full-package build>.<current patch build>`. The latest full Android package is build 470, so patch build 471 is **0.470.471**, never 0.379.471 or 0.452.471. Update the middle component whenever the approved full-package baseline changes. This release numbering is separate from immutable legacy updater transport/signing channel identifiers; preserve those compatibility channels and published records.

- Android **0.470.476** was published on 2026-12-10: stone combat controls default to option2, and the user-confirmed bottom-left `SettingsSwitch` shows circular background OFF=2/ON=1 in review builds. V6 supersedes00118 with simultaneous cell-domino/stone-VS opening, 75% VS fade and Black900 countdown. Review gating lives in patch resources, not a new native project setting. Full APK baseline stays **0.470.470**, versionCode **477**; all three Android PCK channels and patch-only policy are updated, without forced reinstall. Windows remains **0.470.474**. See `docs/combat-stone-v6-0.470.476.md` and root `build/qa-stone476`. This is the latest Android release record; older bullets below are historical.

- Android **0.470.475** was published on 2026-12-10 with approved RES053 male/female V3 color v4 PNGs, walk96/carry64 indexing and continuous body scale. Full APK baseline remains **0.470.470**, versionCode **476**. All three signed Android compatibility channels and patch-only policy are updated; no forced reinstall. Windows remains **0.470.474**. See `docs/residents-v3-0.470.475.md` and root `build/qa-residents475` for source/pins, targeted verification and device-performance limitations. This newer Android record supersedes the historical Android 473 status in the Windows-release record below.

- Windows full package and cumulative update **0.470.474** were published on 2026-12-10. Exact new EXE baseline evidence is in root `build/full-baseline-windows-0.470.474/reference`. Preserve the existing Windows 444 compatibility channel/reference (`full-baseline-windows-0.442.444/published-reference`) for existing clients; do not use the new EXE's reference to build a patch advertised to old 444 clients. Android public version remains **0.470.473**, full APK baseline **0.470.470**. See `docs/windows-full-0.470.474.md` for verification and pins.

- Share instructions, builds, or QA artifacts to a handoff folder only when the user explicitly requests sharing. Ordinary development and publication do not authorize handoff copies. This latest user rule overrides automatic sharing instructions below.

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

## 아수스 개발 내부 공유 최신 기준 (2026-12-07 사용자 변경)

- 앞으로 아수스의 패치 지시서·개발 빌드·검수 결과를 공유하는 기준 위치는 `E:/shared-handoff/dev`이다. 내부 인계에 Google Drive를 사용하지 않는다. 기존 원본·공유 폴더·출시 기록은 별도 요청 없이 이동하거나 삭제하지 않는다.
- 하위 작업 폴더는 `5자리 순번-YYYYMMDDHHmm-작업명` 형식이며 시간은 한국 시간(Asia/Seoul)이다. 새 폴더 생성 전에 실제 공유 폴더 목록을 확인하여 순번·이름 충돌을 피한다.
- 디자인 확정 에셋은 `E:/shared-handoff/design`, 기획 기준은 `E:/shared-handoff/plan`에서 확인한다. 디자인·기획 원본을 개발 폴더로 다시 복제하지 말고 정확한 원본 경로와 적용 버전을 기록한다.
- 같은 산출물을 다시 올리지 않는다. 이미 공유된 파일은 기존 작업 폴더의 전체 경로로 참조하고, 새 파일 여부는 필요한 경우 해시로 확인한다. 새 확정 산출물은 해당 dev 작업 폴더에 한 번만 공유한다.
- 공식 빌드 생성·공개 배포는 기존 `scripts/build-release.ps1`, `scripts/publish-release.ps1` 및 저장소 `build/` 경로를 계속 사용한다. 사용자 지정 dev 공유는 내부 인계용이며, 이 범위에서는 이번 지시가 이전의 build 외 배포 사본 금지 기준에 우선한다. 동일한 내부 인계 파일을 여러 작업 폴더로 중복 배치하지 않는다.
- 내부 전달 완료 채팅에는 참조할 작업 폴더의 전체 경로와 적용 버전만 남긴다. 미검증 항목·빌드 결과·세부 적용 목록은 해당 작업 폴더의 전달문/검수 기록에 기재한다. 파일이 없거나 사용자 결정이 필요하면 필요한 확인은 별도로 요청한다.

## 검수·전달 기본값 (2026-12-07 사용자 확정)

- 특별히 실기 검증을 별도로 요청하지 않는 한, 내부 검증 후 문제가 없으면 배포한다. 실기 연결을 기본 배포 조건으로 요구하지 않는다. 실기 미검수는 검수 기록에 명확히 기재한다.
- 공유문·지시문·빌드·검수 자료는 지정된 로컬 공유 작업 폴더에 정리한다. 전달은 대표님이 직접 하므로 다른 담당자에게 도구로 메시지를 보내지 않는다. 완료 채팅에는 복사할 짧은 전달문(작업 폴더 전체 경로와 적용 버전)만 작성한다. 이전의 담당자 직접 전달 허용 지시보다 이 최신 지시가 우선한다.

- Every tenth published version (final version component divisible by 10), after required releases and update verification, clean obsolete Gradle intermediates, temporary exports and hash-verified disposable duplicates once; record D: free space before/after. Preserve source work, originals, saves, backups, signing, published installers, release records, patch chains and rollback.
