# Getting started

## Include the framework

Add one line to your program:

```purebasic
EnableExplicit
XIncludeFile "Talos.pbi"
UseModule Talos
```

`XIncludeFile` includes the facade only once, even when several of your own
modules include it. The project directory must be reachable from the file
doing the include; PureBasic resolves relative paths against the including
file.

## Initialization

There is no mandatory startup call. Timing, the capture pool, the logger
mutex and `PrintWindow` are initialized lazily by the first function that
needs them. `TalosInit()` is public for code that wants to force this work
early.

`Shutdown()` releases pooled capture surfaces, the log window, low-level
hooks, the cached regular expression, the logger mutex and the dynamically
loaded `user32.dll` handle. It is safe to call more than once. After a
shutdown, the next API call transparently initializes the framework again.
Surfaces that you still hold a pointer to are not freed by `Shutdown()`; call
`FreeCapture()` for them as usual.

## First program

```purebasic
EnableExplicit
XIncludeFile "Talos.pbi"
UseModule Talos

OpenConsole()

PrintN("Talos " + #TALOS_VERSION$)
PrintN("Desktop: " + Str(ScreenGetWidth()) + " x " + Str(ScreenGetHeight()))

Define cursor.TalosPoint
If MousePos(@cursor)
  PrintN("Cursor: " + Str(cursor\x) + ", " + Str(cursor\y))
EndIf

Input()
CloseConsole()
End
```

## Coordinate modes

Three modes are available:

| Constant | Origin |
| --- | --- |
| `#COORD_SCREEN` | Virtual desktop upper-left corner. Default. |
| `#COORD_WINDOW` | Upper-left corner of the target window, including its frame. |
| `#COORD_CLIENT` | Upper-left corner of the target window's client area. |

```purebasic
SetCoordMode(#COORD_CLIENT)
SetTargetWindow(hWnd)

MouseJump(10, 10)              ; 10 px from the client origin
Define *part = CaptureScreen(10, 10, 200, 100)
```

`SetTargetWindow(0)` makes window-relative operations follow the foreground
window. `WinGetPos()` and `WinGetClientRect()` always report screen
coordinates, which is useful when converting capture results back to desktop
positions.

## Error handling

Functions return `#False` (or `0` for pointers) on failure. The reason is
stored globally:

```purebasic
If Not WinActivate(hWnd)
  Select LastError()
    Case #ERR_NO_WINDOW
      Debug "The window disappeared"
    Case #ERR_INVALID_PARAM
      Debug "The handle was invalid"
    Default
      Debug LastErrorString()
  EndSelect
EndIf
```

`ClearError()` resets the state, `ErrorName()` returns a symbolic name such
as `"ERR_TIMEOUT"`, and `ErrorString()` returns a human-readable description.
Inside your own procedures, mirror the framework style:

```purebasic
Procedure.i LoadSomething(path.s)
  If path = ""
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf

  ; ... work ...

  ClearError()
  ProcedureReturn #True
EndProcedure
```

`AG_CHECK(expression)` is available when a helper should return `#False`
immediately after a nested call already set the error.

## Cancellation

Long operations poll a global abort flag. Set it from a hotkey, a second
thread or a GUI button:

```purebasic
If KeyboardIsPressed(#VK_ESCAPE)
  RequestAbort()
EndIf
```

Waits, searches, movement and macro playback then return `#ERR_ABORTED`.
Reset the flag with `ResetAbort()` before starting the next operation. All
sleeps in the framework, including `Sleep()` and `PreciseSleep()`, are
abortable.

## Logging

The logger is quiet by default (`#LOG_WARN`, console target):

```purebasic
SetLoggerLevel(#LOG_DEBUG)
SetLoggerTarget(#LOG_TO_FILE | #LOG_TO_CONSOLE)

SetLogFile(GetTemporaryDirectory() + "talos.log")
LogInfo("application started")
```

Targets can be combined: `#LOG_TO_FILE`, `#LOG_TO_CONSOLE`,
`#LOG_TO_DEBUG` and `#LOG_TO_WINDOW`. The window target creates a small
read-only log window on first use and is closed by `Shutdown()`.

## Defaults

| Setting | Default |
| --- | --- |
| Coordinate mode | `#COORD_SCREEN` |
| Target window | `0` (foreground) |
| Mouse delay | `0` ms |
| Key delay | `0` ms |
| Default wait timeout | `5000` ms |
| Movement frame rate | `60` Hz |
| Template mask color | `$FF00FF` |
| Logger level / target | `#LOG_WARN` / `#LOG_TO_CONSOLE` |

## Building the examples and tests

From the project root, with [Task](https://taskfile.dev) installed:

```
task test
task examples
task build
task bench
task clean
```

`scripts/build.ps1` locates PureBasic x64 and x86, then uses both
`pbcompiler.exe` (fasm) and `pbcompilerc.exe` (C). Missing installations are
skipped. Outputs go to `build/`; source files are never modified.
