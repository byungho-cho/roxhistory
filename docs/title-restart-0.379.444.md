# Temporary start-screen action — 0.379.444

The village back/exit dialog and settings start-screen button now save the current player position and use the same native restart mechanism already used after PCK installation. Android uses `OS.create_instance`; desktop uses restart-on-exit followed by existing cleanup. Repeated taps are guarded. A failed Android restart releases the guard and leaves the village available with a retry notice.

The previous route only redrew the title within the same game instance and retained `title_check_attempted`, so it did not check for newly published updates. A fresh launch runs the existing opening/title manifest check and cached-pack mount. No updater, signing, native baseline, gameplay or video changes are required. Both actions keep their temporary “시작 화면” labels as requested.

Internal test `res://tests/title_restart_444.gd --test-ui` verifies the actual settings and exit-dialog bindings, saving before the request, duplicate-input protection, failure recovery and retry: 9 checks, zero failures. The restart primitive is overridden in this test to avoid terminating its test process. Startup video/backend handoff remains covered by `launch_entry_tests.gd`; its old in-process title-return expectations are replaced by the restart test. Physical Android relaunch is not separately verified.

Compatible Android PCK build/publication results and native-cache checks are recorded separately under repository `build/`. No new full APK or handoff copy is required.
