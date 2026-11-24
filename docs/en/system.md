# System services

Three services that most automation scripts eventually need: the clipboard,
DPI awareness and process control. They live in `util/` and follow the same
error model as the rest of the framework.

## Clipboard

| Function | Notes |
| --- | --- |
| `ClipboardSetText(text)` | Writes Unicode text (`CF_UNICODETEXT`) |
| `ClipboardGetText()` | Returns `""` when the clipboard has no text |
| `ClipboardSetImage(*img)` | Writes a capture as a bitmap (`CF_DIB`, `CF_BITMAP`, `CF_DIBV5`) |
| `ClipboardGetImage()` | Returns a new surface, or `0` with `#ERR_NOT_FOUND` |
| `ClipboardClear()` | Empties the clipboard |
| `ClipboardSequence()` | Sequence number, changes on every modification |
| `ClipboardWaitChange(timeout, sequence, *outSequence)` | Waits for the next change |

Copying the region under the cursor is one line:

```purebasic
Define *shot.TalosImage = CaptureScreen(0, 0, 640, 480)
If *shot
  ClipboardSetImage(*shot)     ; now paste it anywhere
  FreeCapture(*shot)
EndIf
```

Reading an image back gives a surface that belongs to the caller:

```purebasic
Define *pasted.TalosImage = ClipboardGetImage()
If *pasted
  CaptureSave(*pasted, "pasted.png")
  FreeCapture(*pasted)
EndIf
```

### Waiting for a change

`ClipboardWaitChange(timeout)` inside the usual wait contract uses the default
timeout and honours `RequestAbort()`. `timeout = -1` means "default timeout",
not "forever".

Sampling the sequence number inside the call is convenient but can miss a
change that happened while the script was doing something else. When that
matters, sample first and pass the value in:

```purebasic
Define before = ClipboardSequence()
KeyboardHotKey(#VK_CONTROL, #VK_C)     ; another application fills the clipboard
If ClipboardWaitChange(3000, before)
  Define text.s = ClipboardGetText()
EndIf
```

The optional `*outSequence.Integer` receives the new sequence number, which is
handy for a loop:

```purebasic
Define sequence = ClipboardSequence()
Repeat
  If ClipboardWaitChange(5000, sequence, @sequence)
    Debug ClipboardGetText()
  EndIf
Until AbortRequested()
```

**Notes**

- The clipboard is a shared, single-slot resource: another application can
  replace the content at any time, so treat a get as a snapshot.
- Both setters replace *all* formats. Writing text removes a previously copied
  image and vice versa.
- `ClipboardOpen()` is retried for 200 ms before `#ERR_BUSY` is reported, which
  covers the common case of another process holding the clipboard briefly.

## DPI awareness

Without DPI awareness Windows virtualizes coordinates: `GetCursorPos()` and
`GetWindowRect()` return logical pixels while a GDI screen capture returns
physical pixels. On a 150% monitor that mismatch moves every click by a third
of the distance.

`TalosInit()` therefore calls `SetProcessDpiAwarenessContext` with
`DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2` before it does anything else. This
must happen before the first window of the process exists, so the framework
does it in the first Talos call; create your own windows afterwards.

| Function | Notes |
| --- | --- |
| `SetDpiAuto(enabled)` | Opt out before the first Talos call; returns `#True` |
| `GetDpiAuto()` | Whether the automatic request is enabled |
| `GetDpiAwareness()` | `#DPI_AWARENESS_NONE`, `_SYSTEM` or `_PER_MONITOR` |
| `GetDpiScale(hWnd = 0)` | Scale of that window's monitor, or of the cursor monitor |
| `LogicalToPhysical(x, y, *x, *y, hWnd = 0)` | 96 DPI pixels to physical pixels |
| `PhysicalToLogical(x, y, *x, *y, hWnd = 0)` | Physical pixels to 96 DPI pixels |

Fallbacks are automatic and silent: per-monitor v1 through SHCore on
Windows 8.1, then system awareness. `GetDpiAwareness()` reports what Windows
actually assigned, so a script can log it.

```purebasic
TalosInit()
Debug "awareness " + Str(GetDpiAwareness()) +
      ", scale " + StrD(GetDpiScale(), 2)
```

### Coordinates stay physical

Every public coordinate - capture regions, `MouseJump`, `MouseMove`,
`WaitPixel`, window rectangles - is a physical pixel. That is what
`SetCursorPos` and screen capture use in a per-monitor aware process, so no
conversion is needed for normal scripts.

The converters are for coordinates that come from a source that reports
logical pixels, such as an inspector running as a DPI-unaware process:

```purebasic
Define physicalX, physicalY
LogicalToPhysical(320, 240, @physicalX, @physicalY, hWnd)
MouseClickAt(physicalX, physicalY)
```

**Limits**

- Windows caches the awareness of a process. `SetDpiAuto(#False)` after
  `TalosInit()` has run cannot undo it; call it first.
- Scale conversion is relative to 96 DPI. With mixed-DPI monitors the OS also
  offsets coordinates of unaware processes, so converting a point that came
  from another monitor's coordinate space is approximate. Prefer reading
  physical coordinates with Talos in the first place.
- A host program with its own GUI may want to keep PureBasic's own scaling
  behaviour. Call `SetDpiAuto(#False)` before the first Talos function in that
  case and convert explicitly where needed.

## Processes

| Function | Notes |
| --- | --- |
| `Run(exe, args = "", workingDir = "")` | Starts a program, returns its PID |
| `RunWait(exe, args = "", timeout = -1, workingDir = "")` | Waits and returns the exit code |
| `ProcessExists(pid)` | `#True` while the process runs |
| `ProcessClose(pid)` | Terminates the process |
| `ProcessGetName(pid)` | `"notepad.exe"` |
| `ProcessGetPath(pid)` | Full executable path |
| `WaitProcessClose(pid, timeout)` | Waits for the process to exit |

```purebasic
Define pid = Run("notepad.exe")
If pid
  WaitWindow("Notepad", 5000)
  ProcessClose(pid)
  WaitProcessClose(pid, 3000)
EndIf
```

### Exit codes and timeouts

`RunWait()` returns the **exit code**, not a boolean. A program that exits with
`0` succeeded; a program that exits with `7` still ran successfully and the
call returns `7`. Failures to start the program return `#False` with
`#ERR_FILE`, and `LastError()` stays `#ERR_OK` for every completed run.

`timeout = -1` in `RunWait()` means **no limit**, unlike the `Wait*` functions
where `-1` selects the default timeout. Killing a long-running program because
of a default timeout would be destructive, so the caller has to ask for a
timeout explicitly. When the timeout expires the process is terminated and the
call returns `#False` with `#ERR_TIMEOUT`.

`Run()` closes the PureBasic program handle immediately; the started process
keeps running and is identified by its PID.

### Termination and permissions

`ProcessClose()` calls `TerminateProcess()`, so the target gets no chance to
save work. Prefer `WinClose()` and `WaitProcessClose()` for applications that
should shut down cleanly, and keep `ProcessClose()` for hung helpers.

`#ERR_ACCESS` means the process exists but the security context does not allow
the operation - for example a non-elevated script trying to terminate an
elevated program. `#ERR_NOT_FOUND` means the PID is gone.

### The `Run` name

`Lib/Testing.pb` defines a macro called `Run(TestName)`. Inside a test
translation unit that includes Testing.pb, write `Talos::Run(...)` to reach the
process function. This affects only test programs.

## See also

- [Hotkeys](hotkeys.md) - global combinations built on the same system APIs
- [Waits](waits.md) - the timeout conventions used by `ClipboardWaitChange`
  and `WaitProcessClose`
