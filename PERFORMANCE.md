# PERFORMANCE (budgets are acceptance criteria)

Reference device: a low-end Android phone with 3 GB RAM, Android 10, mid-2019 CPU (tier T1). Measure on it or the nearest emulator profile and write real numbers in the Results table. A budget that has no measured result by P22 blocks the release.

## Budgets

| Area | Budget | Measured by |
|---|---|---|
| Cold start to interactive chat list | under 1.2 s (T1), under 0.7 s (T3) | macrobenchmark, P22 |
| Warm start | under 400 ms | macrobenchmark |
| Open a chat with 10,000 messages | first frame under 150 ms | integration test |
| Scroll chat and list | 60 fps, under 1% janky frames | frame timing test |
| Send tap to bubble | under 100 ms | widget test with clock |
| Message delivered, both online | p95 under 400 ms on good network | server load test |
| Search 100,000 messages | first results under 200 ms | benchmark |
| Idle battery (app in background) | under 1% per hour | battery run |
| APK size (arm64, store split) | under 60 MB without models | build report |
| Memory, chat open | under 220 MB T1 | profiler |
| Vault open and first thumbnail | under 400 ms | benchmark |
| Backup incremental run | no UI jank; under 5% battery per full run | battery run |
| Gateway p95 for read endpoints | under 80 ms | load test |

## Rules
See ARCHITECTURE.md "Performance rules". Regression of more than 10% against the last recorded result fails the slice.

## Results
| Date | Slice | Metric | Value | Device | Command |
|---|---|---|---|---|---|
