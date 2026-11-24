<p align="center">
  <img src="assets/talos-logo.svg" alt="Talos.pb" width="420">
</p>

<h1 align="center">Talos.pb</h1>

<p align="center">
  A modular GUI-automation framework for PureBasic and the Windows API.
</p>

Talos.pb captures the screen, finds pixels and images, moves the mouse, types
text, inspects windows and controls, waits for conditions, and records or
replays input macros. It is written in pure PureBasic on top of User32, Gdi32
and Kernel32 only: no external DLLs, no computer-vision libraries and no
Python runtime.

## Highlights

- **One include line.** `XIncludeFile "Talos.pbi"` exposes the `Talos` module.
- **Vision on reusable buffers.** Capture once, then run fast pixel and
  template searches without further GDI calls.
- **Exports anywhere.** Captures convert to PureBasic images for Canvas or
  gadgets, and save to PNG, BMP or JPEG in one call.
- **Honest coordinate modes.** Screen, window and client coordinates are
  honoured by capture, mouse movement and waits.
- **Human-like input.** Straight and cubic-bezier movement, relative movement
  for DirectInput games, Unicode typing, scan-code keys and hotkeys.
- **Global hotkeys.** Register a combination through `RegisterHotKey`, or
  swallow it with a low-level hook when another program owns it.
- **Clipboard and processes.** Images and text through the Windows clipboard;
  start, wait for, inspect and terminate programs by PID.
- **DPI aware by default.** Per-monitor v2 awareness at startup, with
  physical/logical converters for foreign coordinate sources.
- **Window and control automation.** Exact, contains, prefix and regex title
  matching; background input through posted messages.
- **Interruptible waits.** Window, close, active, pixel, image and key waits
  all return `#ERR_ABORTED` when `RequestAbort()` is called.
- **Macro recorder.** Low-level keyboard and mouse hooks write a versioned
  binary macro file that can be replayed at variable speed.
- **Unified errors, no silent failures.** Every fallible function reports a
  code through `LastError()` and `LastErrorString()`, and the code is
  thread-local.
- **Optional logging.** Console, file, debugger or an on-demand log window.
- **Reproducible benchmarks.** Five programs in `bench/` report p50/p95/p99
  for the operations that dominate a vision-driven script.

## Requirements

- Windows 10 or later (x64 or x86).
- PureBasic 6.41 or newer.
- No third-party runtime components.

## Quick start

```purebasic
EnableExplicit
XIncludeFile "Talos.pbi"
UseModule Talos

; Capture a 640x480 region and look for a known color.
Define *screen.TalosImage = CaptureScreen(0, 0, 640, 480)
If *screen
  Define x, y
  If PixelSearch(*screen, $FF0000, 8, @x, @y)
    If MouseClickAt(x, y, #MOUSE_LEFT, #CLICK_MOVE)
      LogInfo("Clicked the red pixel at " + Str(x) + ", " + Str(y))
    EndIf
  EndIf
  FreeCapture(*screen)
EndIf

If LastError() <> #ERR_OK
  Debug "Talos error: " + LastErrorString()
EndIf
```

More complete programs live in the [examples](examples) directory:

| Example              | Shows                                                  |
| -------------------- | ------------------------------------------------------ |
| `01_HelloWorld`      | Version, screen size, cursor position, abortable sleep |
| `02_FindPixelClick`  | Capture a window client area, find a color, click it   |
| `03_FindImageClick`  | Build a template, find it on screen, click it          |
| `04_WaitForWindow`   | `WaitWindow` / `WaitWindowClose` and timeout handling  |
| `05_MacroRecord`     | Record synthetic input and replay it                   |
| `06_GameDirectInput` | Relative movement, scan-code keys, held keys           |

## Coordinate modes

Every input and capture coordinate depends on the active mode:

| Mode            | Origin                                                      |
| --------------- | ----------------------------------------------------------- |
| `#COORD_SCREEN` | Upper-left corner of the virtual desktop (default)          |
| `#COORD_WINDOW` | Upper-left corner of the target window, including its frame |
| `#COORD_CLIENT` | Upper-left corner of the target window's client area        |

Set the mode with `SetCoordMode()` and the reference window with
`SetTargetWindow()`. Passing `0` as the target follows the foreground window.
`MousePos()` and `MouseIn()` return and compare coordinates in the same mode
that `MouseJump()` accepts, so round trips are consistent.

## Project layout

```
Talos.pbi            Single public include (module facade)
core/                Types, errors, configuration, logger, init
util/                Timing, monitors, DPI, clipboard and processes
vision/              Capture pool, pixel search, templates, image search
input/               Mouse, keyboard, macro hooks, global hotkeys
window/              Window discovery, controls, interruptible waits
bench/               Performance benchmarks (see docs/en/benchmarks.md)
examples/            Six runnable examples
tests/               Unit suite and the test window support code
docs/en, docs/ru     English and Russian documentation
scripts/build.ps1    Compiler detection, tests and example builds
scripts/bench.ps1    Benchmark driver
Taskfile.yml         Task shortcuts (test, examples, bench, clean)
assets/              Logo and documentation images
Lib/Testing.pb       Test framework used by the suite
```

## Building and testing

The suite is compiled and executed for every installed architecture and
backend. Missing compilers are skipped, so a machine with only x64 still
works.

```
task test          # every available compiler, both architectures
task test-x64      # x64 only
task test-x86      # x86 only
task examples      # compile all six examples
task build         # tests plus examples
task bench         # run the performance benchmarks (x64/fasm)
task clean         # remove the build directory
```

The test runner compiles with either `pbcompiler.exe` (fasm backend) or
`pbcompilerc.exe` (C backend). Compiler directories are configured at the top
of `Taskfile.yml`; they default to the standard PureBasic install paths.

The suite exercises every public API entry point: errors, configuration,
abort handling, logging, timing, screen information, capture surfaces, pixel
searches, template loading and matching, geometric filters, mouse input,
keyboard input, macro recording and playback, window discovery and
management, control automation, wait conditions, clipboard text and images,
DPI awareness, process control, thread-local errors, global hotkeys and full
shutdown followed by transparent reinitialization.

## Documentation

- [Documentation index (English)](docs/en/README.md)
- [Documentation index (Russian)](docs/ru/README.md)
- [Cheat sheet](CHEATSHEET.md)
- [API reference (English)](docs/en/api-reference.md)
- [API reference (Russian)](docs/ru/api-reference.md)
- [Benchmarks (English)](docs/en/benchmarks.md) /
  [Benchmarks (Russian)](docs/ru/benchmarks.md)

## Design notes

- Capture surfaces are 32-bit top-down BGRA DIB sections. Public colors are
  `$RRGGBB`; the alpha channel is ignored by comparisons.
- `CaptureScreen()`, `CaptureWindow()` and `CaptureWindowClient()` return
  surfaces checked out of a small pool. Call `FreeCapture()` when done; the
  buffer then becomes reusable for the next capture.
- `PrintWindow` is resolved dynamically from `user32.dll`, because it is not
  part of the fixed PureBasic API table.
- Long operations poll the abort flag. `Sleep()` and `PreciseSleep()` are the
  single timing gate used by movement, waits and macro playback.
- The macro format starts with the `TLOS` magic and a version number; unknown
  versions are rejected with `#ERR_NOT_SUPPORTED` instead of being misread.
- `LastError()` is stored in a TLS slot, so worker threads do not overwrite the
  calling thread's code. Threads that cannot allocate a slot share a fallback.
- DPI awareness is requested in `TalosInit()` before any window exists.
  Public coordinates stay physical; the converters only apply the scale factor.
- Global hotkeys are serviced by a dedicated pump thread that owns the
  message-only window and the low-level hook; no user callback runs there.

## Status

Talos.pb 1.0.0. The 33-test suite passes on x64/x86 with both the fasm and C
backends, and the five benchmarks are re-runnable with `task bench`.
