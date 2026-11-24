# Talos.pb documentation

Talos.pb is a PureBasic framework for desktop automation on Windows. It
combines four building blocks:

1. **Vision** — capture the screen or a window, search it for colors and
   image templates, export captures to PureBasic images or PNG/BMP/JPEG.
2. **Input** — move the mouse, click, drag, scroll, type Unicode text, press
   keys and send DirectInput-friendly scan codes.
3. **Windows and controls** — find windows by title, class or process ID,
   manage them, and read or write controls in the background.
4. **Orchestration** — interruptible waits, macro recording and playback, a
   unified error model and optional logging.

## Guides

| Guide | Contents |
| --- | --- |
| [Getting started](getting-started.md) | Include, initialize, errors, abort, logging, build |
| [Vision](vision.md) | Capture surfaces, pixel search, templates, image search, filters, export and saving |
| [Input](input.md) | Mouse and keyboard functions, coordinate modes, delays |
| [Windows and controls](windows.md) | Title matching, window management, background controls |
| [Waits](waits.md) | Window, close, active, pixel, image and key waits |
| [Macros](macros.md) | Recording, binary format, playback, limitations |
| [System services](system.md) | Clipboard text and images, DPI awareness, process control |
| [Hotkeys](hotkeys.md) | Global combinations, soft and hook-based modes |
| [Errors and logging](errors-logging.md) | Error codes, `LastError`, logger targets |
| [Benchmarks](benchmarks.md) | Timing method and reference numbers |
| [API reference](api-reference.md) | Compact list of every public function |

The Russian documentation mirrors these guides in [../ru](../ru/README.md).

## Naming and access

Everything public lives in the `Talos` module:

```purebasic
XIncludeFile "Talos.pbi"

Talos::SetCoordMode(Talos::#COORD_CLIENT)
Define hWnd = Talos::WinExist("Untitled - Notepad")
```

Add `UseModule Talos` once to drop the prefix:

```purebasic
XIncludeFile "Talos.pbi"
UseModule Talos

SetCoordMode(#COORD_CLIENT)
```

The `AG_*` macros are thin aliases for the most common core calls, for code
that prefers the classic AutoGUI-style spelling:

| Macro | Equivalent |
| --- | --- |
| `AG_LastError()` | `LastError()` |
| `AG_LastErrorString()` | `LastErrorString()` |
| `AG_SetCoordMode(mode)` | `SetCoordMode(mode)` |
| `AG_RequestAbort()` | `RequestAbort()` |
| `AG_AbortRequested()` | `AbortRequested()` |
| `AG_ResetAbort()` | `ResetAbort()` |
| `AG_Sleep(ms)` | `Sleep(ms)` |
| `AG_GetDpiScale(hWnd = 0)` | `GetDpiScale(hWnd)` |
| `AG_LogicalToPhysical(x, y, *x, *y, hWnd = 0)` | `LogicalToPhysical(...)` |
| `AG_PhysicalToLogical(x, y, *x, *y, hWnd = 0)` | `PhysicalToLogical(...)` |
| `AG_CHECK(expression)` | `If Not (expression) : ProcedureReturn #False : EndIf` |

## Conventions used by this documentation

- Colors are `$RRGGBB` integers, for example `$FF0000` for red.
- Coordinates are integers interpreted through the active coordinate mode.
- `#True` / `#False` follow PureBasic conventions.
- A return value of `0` from a pointer-returning function means failure.
- Functions that return `#False` set a code readable with `LastError()`.
- Optional output pointers may be `0` when the value is not needed.
