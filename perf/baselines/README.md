<!-- @summary Stored performance baselines for the three reference phones (T1, T2, T3), written by tools/perf-collect.mjs. -->
# perf/baselines
Real measurement baselines, one file per reference phone: `t1.json`, `t2.json`, `t3.json`.

Run `tools/perf-collect.mjs` on each phone with the arm64 release split APK. The collector checks the new trace with `tools/perf-gate.mjs`, then stores the baseline only when it passes the budgets and the 10% regression rule. Do not hand-edit these files.
