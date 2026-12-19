# Platform performance bench

Runs: 6 (a2eef2a4 to 17c63954). Source rows: `bench/perf/results/rows.jsonl`. Charts of the local rows use one point for each commit. The edge chart has the edge rows of the post-merge job (CPU time of the real runtime). The instruction charts are workerd instructions for each request with the idle rate subtracted.

### Instructions per request, small (M)

- Line 1: small, steady

```mermaid
xychart-beta
    title "Instructions per request, small (M)"
    x-axis ["a2eef2a", "2ed8a2f", "a9005cf", "5c4600a", "9f87819", "17c6395"]
    y-axis "M instructions" 3.4146 --> 3.774
    line [3.5943, 3.5943, 3.5943, 3.5943, 3.5943, 3.5943]
```

### Cold extra of the first request, small (M)

- Line 1: first request minus steady

```mermaid
xychart-beta
    title "Cold extra of the first request, small (M)"
    x-axis ["a2eef2a", "2ed8a2f", "a9005cf", "5c4600a", "9f87819", "17c6395"]
    y-axis "M instructions" 154.95 --> 171.26
    line [163.1, 163.1, 163.1, 163.1, 163.1, 163.1]
```

### Instructions per request, other scenarios (M)

- Line 1: search
- Line 2: releases
- Line 3: closure
- Line 4: compat
- Line 5: mixed-ro

```mermaid
xychart-beta
    title "Instructions per request, other scenarios (M)"
    x-axis ["a2eef2a", "2ed8a2f", "a9005cf", "5c4600a", "9f87819", "17c6395"]
    y-axis "M instructions" 2.9302 --> 20.643
    line [4.4062, 4.4062, 4.4062, 4.4062, 4.4062, 4.4062]
    line [4.6469, 4.6469, 4.6469, 4.6469, 4.6469, 4.6469]
    line [19.167, 19.167, 19.167, 19.167, 19.167, 19.167]
    line [5.6463, 5.6463, 5.6463, 5.6463, 5.6463, 5.6463]
    line [14.894, 14.894, 14.894, 14.894, 14.894, 14.894]
```

### Crossings per request (JS/wasm calls, exact)

- Line 1: small
- Line 2: closure
- Line 3: mixed-ro

```mermaid
xychart-beta
    title "Crossings per request (JS/wasm calls, exact)"
    x-axis ["a2eef2a", "2ed8a2f", "a9005cf", "5c4600a", "9f87819", "17c6395"]
    y-axis "calls" 1.05 --> 6.45
    line [0, 0, 1.5, 1.5, 1.5, 1.5]
    line [0, 0, 6, 6, 6, 6]
    line [0, 0, 3.925, 3.925, 3.925, 3.925]
```

### Allocations per request

- Line 1: small
- Line 2: closure
- Line 3: mixed-ro

```mermaid
xychart-beta
    title "Allocations per request"
    x-axis ["a2eef2a", "2ed8a2f", "a9005cf", "5c4600a", "9f87819", "17c6395"]
    y-axis "allocs" 0 --> 1726.1
    line [154.5, 154.5, 154.5, 154.5, 154.5, 130]
    line [1572.5, 1572.5, 1572.5, 1572.5, 1581, 1464.3]
    line [1398.9, 1398.9, 1398.9, 1398.9, 1372.4, 1274.8]
```

### Size of app.wasm and its largest function (KB)

- Line 1: app.wasm
- Line 2: largest function

```mermaid
xychart-beta
    title "Size of app.wasm and its largest function (KB)"
    x-axis ["a2eef2a", "2ed8a2f", "a9005cf", "5c4600a", "9f87819", "17c6395"]
    y-axis "KB" 0 --> 5447.5
    line [3491.5, 3491.5, 3491.5, 3493.1, 4961.5, 3868.8]
    line [144.61, 144.61, 144.61, 144.61, 159.72, 101.36]
```

### Peak wasm memory (MB)

- Line 1: small
- Line 2: closure
- Line 3: mixed-ro

```mermaid
xychart-beta
    title "Peak wasm memory (MB)"
    x-axis ["a2eef2a", "2ed8a2f", "a9005cf", "5c4600a", "9f87819", "17c6395"]
    y-axis "MB" 1.9625 --> 3.1625
    line [2.0625, 2.0625, 2.0625, 2.125, 2.125, 2.125]
    line [2.8125, 2.8125, 2.8125, 2.875, 2.875, 3.0625]
    line [2.75, 2.75, 2.75, 2.9375, 2.9375, 3.0625]
```

### Latest run (17c63954, 2026-12-19T12:19:58Z, nightly nightly-2026-12-18-7727458)

| Scenario | M ins (perf) or Ir (vg) per request | Cold extra, M ins | Allocs per request | Peak memory, MB |
| --- | --- | --- | --- | --- |
| small |  |  | 130.0 | 2.1 |
| search |  |  | 178.6 | 2.1 |
| releases |  |  | 177.1 | 2.5 |
| closure |  |  | 1464.3 | 3.1 |
| compat |  |  | 333.1 | 2.1 |
| mixed-ro |  |  | 1274.8 | 3.1 |

app.wasm 3869 KB, largest function 101 KB.
