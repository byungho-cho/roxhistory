# Android update-screen recovery — 0.379.441

A restored download can reach a state before configure_launch creates its view. The former new view had empty, visible action buttons until another phase change. Also visibility_changed reset progress and verified completion to zero on every show. Reproduced both against 440 before modifying code.

Initialize the view from controller state on creation and visibility restore, in the patchable view as well as the current controller. This retains compatibility with already installed bootstrap code. Visibility only restarts ambient animation; completion clears only when an actual new transfer reports progress below one. Failure presents Retry and Continue with installed version. Completion retains the restart-only path. No changes to saves, signature/hash checks, cache validation or battle rules.

Internal source checks: 18 state/action assertions pass; actual failure-escape action followed by StartGame reaches the saved village with state unchanged. Existing transition fixture teardown ObjectDB/resource warnings remain; physical Fold not tested per user policy. Native-baseline and public-release checks are recorded separately in build/qa-0.379.441.json and deployment-0.379.441.json.

No handoff copies: latest user instruction requires an explicit sharing request. Android only, existing signing identity and baseline436 retained. Publish compatible updates first and full APK second. The full APK is also the manual recovery route for users trapped on a previously loaded broken updater; overwrite installation retains saved progress with the existing signing identity. Do not advise uninstalling.
