# Honest loading activity — 0.452.468

The 467 fix animated the sheen only; it did not solve the misleading percentage. The user still sees 26%. A cold desktop trace reproduces the root cause: after 27 resources are ready, deer_hunt_screen.gd is the sole pending resource. Its engine progress stays at 0 during dependency parsing. The weighted aggregate stays 29.67% from early loading until completion, then jumps to 100%. The cold trace entered hunt at 8040 ms without hanging. Device percentages depend on the requested resource set and cache.

Because this phase has no measurable intermediate progress, the loading card now uses a looping activity band with the status 불러오는 중. It does not represent elapsed time or a completed fraction. At true resource completion it can display 준비 완료; the existing readiness gate controls entry. No timers or fabricated percentages advance loading, and no cache, timeout, cancellation, battle or model behavior changes.

Internal native UI test: 18 checks, including activity-bar pixel motion at held status, no percent text, no premature completion at 99%, completion only at 100%, inactive-app pause, no per-frame UI construction, and compact/Fold-sized layout. Physical Fold validation is not claimed.
