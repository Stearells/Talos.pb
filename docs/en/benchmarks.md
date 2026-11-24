# Benchmarks

The five programs in `bench/` isolate the cost of the operations that dominate
a vision-driven script. They are small enough to keep in the repository and
deterministic enough to compare across builds.

## Running

```powershell
task bench

# one program only
powershell -NoProfile -File scripts\bench.ps1 -Filter "bench_mouse*"
```

`scripts/bench.ps1` compiles every `bench/*.pb` with the x64/fasm compiler,
runs the binaries from `build\bench\` and writes the combined output to
`build\bench\results.txt`. The programs run against the live desktop, so keep
the machine otherwise idle for comparable numbers.

## Method

- Every program initializes Talos normally, so the numbers include the same
  code paths a script gets, not a special build.
- A timing sample is one `QueryPerformanceCounter()` pair around a single
  public call. The mean is reported next to the percentiles because a mean
  alone hides the tail that causes flaky automation.
- Percentiles are taken after sorting the samples, at position
  `round((n - 1) * p)`.
- Capture is measured per call, and the returned surface is released after the
  sample. Clipboard measures a full `ClipboardSetImage` + `ClipboardGetImage`
  round trip, because the hand-off to Windows is the interesting part.
- `MouseMove` includes frame pacing by design: 500 px become 62 steps at the
  configured 60 Hz, which is ~1 s. The cursor is teleported back before each
  iteration, outside the measured interval.

## Programs

| Program | Workload | Iterations |
| --- | --- | --- |
| `bench_pixelsearch.pb` | Full-screen `PixelSearch` for an absent color | 1000 |
| `bench_imagesearch.pb` | `ImageSearch` of a 64x64 template anchored bottom-right | 100 |
| `bench_mouse.pb` | `MouseMove` over 500 px | 100 |
| `bench_capture.pb` | `CaptureScreen` of 640x480 | 1000 |
| `bench_clipboard.pb` | `ClipboardSetImage` + `ClipboardGetImage` of 320x200 | 100 |

The absent color in `bench_pixelsearch.pb` forces a full scan, and the
bottom-right anchor forces `bench_imagesearch.pb` to scan almost the whole
surface. Both avoid "found on the first pixel" results.

## Reference results

Windows 11, Ryzen-class CPU, 1920x1080 primary monitor on a two-monitor
desktop, 100% scaling, PureBasic 6.41 x64/fasm, release build. Milliseconds.

| Benchmark | n | min | p50 | p95 | p99 | max | mean |
| --- | --- | --- | --- | --- | --- | --- | --- |
| PixelSearch 1920x1080 (absent color) | 1000 | 7.62 | 8.62 | 9.76 | 10.12 | 11.36 | 8.72 |
| ImageSearch 64x64 on 1920x1080 | 100 | 9.43 | 10.12 | 11.32 | 11.67 | 11.94 | 10.21 |
| MouseMove 500 px | 100 | 975.8 | 976.0 | 976.0 | 976.0 | 976.1 | 976.0 |
| CaptureScreen 640x480 | 1000 | 10.89 | 16.65 | 17.43 | 18.30 | 22.41 | 16.66 |
| Clipboard image 320x200 (set + get) | 100 | 1.85 | 1.99 | 2.18 | 2.56 | 2.73 | 2.01 |

## Reading the numbers

- A full-screen `PixelSearch` costs about 8.6 ms, so a naiveness check inside a
  `WaitPixel()` poll (50 ms) is cheap. Conversely, a `PixelSearch` per frame in
  a real-time loop caps you at ~115 Hz.
- `ImageSearch` with a 64x64 template costs about 10 ms on 1080p, roughly one
  order of magnitude less than a naive per-pixel template compare would. Still,
  prefer cropping the capture to the region of interest when the target is
  known: the cost scales with surface area.
- `CaptureScreen` at 640x480 is ~17 ms, dominated by the GDI `BitBlt` and the
  buffer allocation. Capture once and search many times; repeated captures are
  the main source of slow automation scripts.
- Clipboard image round trips are ~2 ms, so a clipboard-based hand-off between
  two scripts is inexpensive - but the clipboard is a single shared slot, so it
  is not a queue.
- `MouseMove` is intentionally slow. Use `MouseJump` when the movement does not
  need to be human-like, or lower `SetMoveFps()` when pacing is not important.

## Comparing runs

Numbers depend on the desktop resolution, GPU, DPI scaling, background load and
whether the machine has a compositor working hard. Compare like with like:

- Run benchmarks on an idle desktop, not next to a video call.
- Keep the same monitor layout; a mixed-DPI desktop changes capture cost.
- Read the `environment:` line that every program prints into
  `results.txt` before comparing.
- Use p95/p99 for timeout decisions, not the minimum: a wait that is tight
  against the minimum will fail on a busy machine.
