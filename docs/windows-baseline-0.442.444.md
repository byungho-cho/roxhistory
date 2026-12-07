# Windows full package and cumulative-update baseline — 0.442.444

Windows full package `Roxhistory_0.442.444.exe` contains the current 0.442.444 game, including Bau v38 and temporary start-screen restart. Windows file/product versions match. Android remains on its existing published 0.442.444 compatible updates; no Android installer is rebuilt by this task.

The new Windows executable uses native updater channel `windows-patches-0.442.444`, anchor `2c3e1adafedee1ab5e02893a2feea11be23f577f` and runtime `godot-4.5.1-windows-444`. Its exact embedded PCK and executable SHA/size are extracted and pinned using `extract-windows-patch-reference.py`. The signed initial catalog states no patch is available for this exact baseline, so a fresh full install does not download the already bundled content again.

The existing Windows 379 channel remains immutable and receives a separately verified compatible cumulative pack through explicit `-Windows -LegacyWindows379`. Its previous executable, PCKs, signed records and release tags are retained. Existing clients keep their channel identity through the runtime overlay adapter; no forced replacement or save deletion is introduced.

Distribution artifacts and baseline references stay under repository `build/`. Internal verification, exported executable smoke test, both signed channel checks and public asset hash results are recorded there separately. New full Windows baseline establishment does not rewrite historical installer names or the common version line's approved Android full-package build 442.
