# API reference

All names live in the `Talos` module. With `UseModule Talos` the prefix can be
omitted. Colors are `$RRGGBB`. Optional pointer outputs accept `0`.

## Errors

| Function | Notes |
| --- | --- |
| `LastError()` | Current error code, `#ERR_OK` when clean |
| `LastErrorString()` | Text for the current code |
| `ErrorString(code)` | Text for an explicit code |
| `ErrorName(code)` | Symbolic name, e.g. `"ERR_TIMEOUT"` |
| `ClearError()` | Reset to `#ERR_OK` |
| `SetError(code)` | Set the code and return `#False` |

## Configuration

| Function | Notes |
| --- | --- |
| `SetCoordMode(mode)` | `#COORD_SCREEN`, `#COORD_WINDOW`, `#COORD_CLIENT` |
| `GetCoordMode()` | Active mode |
| `SetTargetWindow(hWnd)` | `0` follows the foreground window |
| `GetTargetWindow()` | Explicit target or `0` |
| `SetMouseDelay(ms)` / `GetMouseDelay()` | Default pause for mouse clicks |
| `SetKeyDelay(ms)` / `GetKeyDelay()` | Default pause for keys and characters |
| `SetDefaultTimeout(ms)` / `GetDefaultTimeout()` | Timeout used by waits |
| `SetMoveFps(fps)` / `GetMoveFps()` | Smooth movement rate, `1..1000` |

## Execution control

| Function | Notes |
| --- | --- |
| `RequestAbort()` | Ask long operations to stop |
| `AbortRequested()` | Read the flag |
| `ResetAbort()` | Clear the flag |
| `Sleep(ms)` | Abortable delay; `#False` when aborted |

## Logging

| Function | Notes |
| --- | --- |
| `SetLoggerLevel(level)` / `GetLoggerLevel()` | `#LOG_DEBUG..#LOG_OFF` |
| `SetLoggerTarget(mask)` / `GetLoggerTarget()` | Combination of `#LOG_TO_*` |
| `SetLogFile(path)` / `GetLogFile()` | `""` disables file output |
| `LogMessage(level, text)` | General entry point |
| `LogDebug(text)` / `LogInfo(text)` / `LogWarn(text)` / `LogError(text)` | Wrappers |

## Lifecycle

| Function | Notes |
| --- | --- |
| `TalosInit()` | Eager initialization (normally automatic) |
| `Shutdown()` | Release pooled surfaces, hooks, log window and libraries |

## Screen and timing

| Function | Notes |
| --- | --- |
| `ScreenCount()` | Number of monitors |
| `ScreenLocate(*pos, screen = 0)` | Monitor origin |
| `ScreenSize(*size, screen = 0)` | Monitor size |
| `ScreenGetRect(*rect)` | Virtual desktop bounds |
| `ScreenGetWidth()` / `ScreenGetHeight()` | Primary monitor size |
| `NowMs()` | Monotonic milliseconds (`.q`) |
| `PreciseSleep(ms)` | High-resolution abortable sleep |

## Capture surfaces

| Function | Notes |
| --- | --- |
| `CaptureScreen(x = 0, y = 0, width = 0, height = 0)` | Desktop region; both sizes `0` mean the whole desktop |
| `CaptureWindow(hWnd)` | Window frame; `PrintWindow` with BitBlt fallback |
| `CaptureWindowClient(hWnd)` | Client area |
| `CaptureCreate(width, height)` | Zero-filled surface |
| `CaptureLoad(path)` | PNG/BMP/JPG file |
| `CaptureFromImage(imageID)` | PureBasic image (any color depth) |
| `CaptureToImage(*img, imageID = #PB_Any, opaque = #True)` | Surface to a PureBasic image (existing depth kept) |
| `CaptureSave(*img, path, format = -1)` | PNG/BMP/JPG file; format from extension or a `#PB_ImagePlugin_*` constant |
| `CaptureFromMemory(*pixels, width, height, stride = 0)` | Raw BGRA |
| `CaptureClone(*img)` | Deep copy |
| `CaptureCrop(*img, x, y, width, height)` | Sub-surface |
| `CaptureFill(*img, color)` | Fill with `$RRGGBB` |
| `FreeCapture(*img)` | Return to the pool (null is safe) |
| `SetPixelAt(*img, x, y, color)` | Write one pixel |
| `GetPixelAt(*img, x, y)` | Read one pixel, `-1` out of range |
| `CaptureWidth(*img)` / `CaptureHeight(*img)` / `CaptureStride(*img)` | Geometry |
| `CaptureData(*img)` | Pointer to the first pixel |
| `CaptureIsValid(*img)` | Signature and buffer check |

## Pixel search

| Function | Notes |
| --- | --- |
| `PixelSearch(*img, color, tolerance, *x, *y, step = 1, variation = -1)` | First match |
| `PixelSearchRegion(*img, x, y, w, h, color, tolerance, *x, *y, step = 1, variation = -1)` | Sub-rectangle |
| `PixelSearchAll(*img, color, tolerance, List hits, step = 1, variation = -1, maxHits = 0)` | All matches; `-1` on error |
| `PixelSearchAny(*img, Array colors.l(1), tolerance, *x, *y, *index = 0, step = 1, variation = -1)` | Several colors |

## Templates and image search

| Function | Notes |
| --- | --- |
| `LoadTemplateFromFile(path, maskColor = -1)` | `-1` uses the default mask |
| `LoadTemplateFromImage(imageID, maskColor = -1)` | From a PureBasic image |
| `CreateTemplate(*img, maskColor = -1)` | Copies the surface pixels |
| `FreeTemplate(*tpl)` | Release a template |
| `GetDefaultMaskColor()` / `SetDefaultMaskColor(color)` | Default `$FF00FF` |
| `ImageSearch(*haystack, *needle, tolerance, *x, *y, minMatch = 100.0, *score = 0, step = 1)` | One match |
| `ImageSearchAll(*haystack, *needle, tolerance, List hits, minMatch = 100.0, maxHits = 0, step = 1)` | All matches; `-1` on error |
| `ImageSearchAny(*haystack, Array templates.i(1), tolerance, *x, *y, *index = 0, minMatch = 100.0, *score = 0, step = 1)` | First matching template |
| `FilterBySize(List hits, minW, minH, maxW = 0, maxH = 0)` | In-place filter |
| `FilterByRect(List hits, x, y, w, h)` | Top-left inside the rectangle |
| `FilterByColorAt(List hits, *img, offsetX, offsetY, color, tolerance)` | State pixel filter |

## Mouse

| Function | Notes |
| --- | --- |
| `MousePos(*pos)` | Cursor position in the active mode |
| `MouseJump(x, y)` | Teleport |
| `MouseMove(x, y, interval = 0)` | Straight animation |
| `MouseMoveBezier(x, y, steps = 0, jitter = 0)` | Curved animation |
| `MouseMoveRelative(dx, dy)` | Relative movement for games |
| `MouseClick(button = #MOUSE_LEFT, interval = -1)` | Click at the cursor |
| `MouseClickAt(x, y, button = #MOUSE_LEFT, mode = #CLICK_JUMP)` | Jump or move, then click |
| `MouseClickRandom(x, y, radius, button = #MOUSE_LEFT)` | Click inside a circle |
| `MouseDoubleClick(button = #MOUSE_LEFT)` | Double click |
| `MouseDown(button = #MOUSE_LEFT)` / `MouseUp(button = #MOUSE_LEFT)` | Hold and release |
| `MouseIn(x, y)` | Exact position check |
| `MouseScroll(delta, horizontal = #False)` | Wheel event |
| `MouseJumpDrag(x, y, interval = 0)` | Teleport drag |
| `MouseMoveDrag(x, y, interval = 0)` | Animated drag |

## Keyboard

| Function | Notes |
| --- | --- |
| `KeyboardWrite(text, interval = -1)` | Unicode text |
| `KeyboardWriteUnicode(text, interval = -1)` | Explicit Unicode variant |
| `KeyboardPress(vKey, interval = -1)` | Virtual key down/up |
| `KeyboardPressDirect(vKey, interval = -1)` | Scan-code press |
| `KeyboardDown(vKey)` / `KeyboardUp(vKey)` | Hold and release |
| `KeyboardHotKey(vKey1, vKey2, vKey3 = #PB_Ignore, interval = -1)` | Key combination |
| `KeyboardHotKeyUnicode(modifiers, char, interval = -1)` | `#MODKEY_*` plus a character |
| `KeyboardIsPressed(vKey)` | Current key state |

## Macros

| Function | Notes |
| --- | --- |
| `MacroRecordStart()` | Install hooks; `#ERR_BUSY` / `#ERR_HOOK` |
| `MacroRecordStop(path)` | Write the versioned binary file |
| `MacroPlay(path, speedFactor = 1.0)` | Synchronous, abortable playback |
| `MacroIsRecording()` | Recording state |
| `MacroEventCount()` | Events in the current or last recording |
| `SetMacroRecordInjected(enabled)` | Record Talos-injected events |
| `SetMacroRecordMouseMove(enabled)` | Record mouse movement |

## Window discovery

| Function | Notes |
| --- | --- |
| `SetTitleMatchMode(mode, caseSensitive = #False)` | Returns the previous mode |
| `GetTitleMatchMode()` / `GetTitleMatchCaseSensitive()` | Current settings |
| `WinExist(title, text = "")` | First matching top-level window |
| `WinActive(title, text = "")` | Matching window only when foreground |
| `WinFindByClass(className, text = "")` | By class name |
| `WinFindByPID(pid)` | First window of a process |
| `WinFindByHwnd(hWnd)` | Validated handle or `0` |
| `WinGetTitle(hWnd)` / `WinGetClass(hWnd)` | Text properties |
| `WinGetPID(hWnd)` | Owning process |
| `WinIsVisible(hWnd)` / `WinIsMinimized(hWnd)` / `WinIsMaximized(hWnd)` | State |

## Window management

| Function | Notes |
| --- | --- |
| `WinActivate(hWnd)` | Activate, restoring if needed |
| `WinForceForeground(hWnd)` | Cross-process foreground switch |
| `WinMove(hWnd, x = #PB_Ignore, y = #PB_Ignore, width = #PB_Ignore, height = #PB_Ignore)` | Move/resize |
| `WinClose(hWnd)` | Post `WM_CLOSE` |
| `WinMinimize(hWnd)` / `WinMaximize(hWnd)` / `WinRestore(hWnd)` | Show state |
| `WinGetPos(hWnd, *rect)` / `WinGetRect(hWnd, *rect)` | Frame rectangle |
| `WinGetClientRect(hWnd, *rect)` | Client rectangle in screen coordinates |

## Controls

| Function | Notes |
| --- | --- |
| `ControlGetHandle(hWnd, className, ctrlText = "")` | Child control lookup |
| `ControlClick(hWnd, ctrlHwnd, button = #MOUSE_LEFT, x = -1, y = -1, clicks = 1)` | Posted mouse messages |
| `ControlSend(hWnd, ctrlHwnd, text, charDelay = 0)` | Posted `WM_CHAR` |
| `ControlGetText(hWnd, ctrlHwnd)` | `WM_GETTEXT` with fallback |
| `ControlSetText(hWnd, ctrlHwnd, text)` | `WM_SETTEXT` |
| `ControlGetRect(hWnd, ctrlHwnd, *rect)` | Screen coordinates |

## Waits

| Function | Notes |
| --- | --- |
| `WaitWindow(title, timeout = -1, text = "")` | Returns the handle |
| `WaitWindowClose(title, timeout = -1, text = "")` | `#True` when gone |
| `WaitActive(title, timeout = -1)` | `#True` when foreground |
| `WaitPixel(x, y, color, tolerance, timeout = -1)` | Screen pixel |
| `WaitImage(*needle, tolerance, timeout = -1, *x = 0, *y = 0, *outCapture = 0)` | Template on the desktop; `*outCapture` receives the matching frame |
| `WaitKey(vKey, timeout = -1)` | Key pressed |

## Clipboard

| Function | Notes |
| --- | --- |
| `ClipboardSetText(text)` | Unicode text (`CF_UNICODETEXT`) |
| `ClipboardGetText()` | `""` when there is no text |
| `ClipboardSetImage(*img)` | Capture as `CF_DIB` / `CF_BITMAP` / `CF_DIBV5` |
| `ClipboardGetImage()` | New surface, or `0` with `#ERR_NOT_FOUND` |
| `ClipboardClear()` | Empties the clipboard |
| `ClipboardSequence()` | Change counter |
| `ClipboardWaitChange(timeout, sequence, *outSequence = 0)` | Waits for the next change |

## DPI

| Function | Notes |
| --- | --- |
| `SetDpiAuto(enabled)` / `GetDpiAuto()` | Opt out before the first Talos call |
| `GetDpiAwareness()` | `#DPI_AWARENESS_NONE`, `_SYSTEM`, `_PER_MONITOR` |
| `GetDpiScale(hWnd = 0)` | Window or cursor monitor scale |
| `LogicalToPhysical(x, y, *x, *y, hWnd = 0)` | 96 DPI pixels to physical |
| `PhysicalToLogical(x, y, *x, *y, hWnd = 0)` | Physical pixels to 96 DPI |

## Processes

| Function | Notes |
| --- | --- |
| `Run(exe, args = "", workingDir = "")` | Returns the PID |
| `RunWait(exe, args = "", timeout = -1, workingDir = "")` | Returns the exit code; `-1` waits forever |
| `ProcessExists(pid)` | Running state |
| `ProcessClose(pid)` | `TerminateProcess` |
| `ProcessGetName(pid)` / `ProcessGetPath(pid)` | Image name and full path |
| `WaitProcessClose(pid, timeout)` | Blocks until the process exits |

## Hotkeys

| Function | Notes |
| --- | --- |
| `HotkeyRegister(id, modifiers, vKey, mode = #HOTKEY_SOFT)` | IDs `1..$BFFF`, at most 64 |
| `HotkeyUnregister(id)` / `HotkeyUnregisterAll()` | Remove registrations |
| `HotkeyIsRegistered(id)` / `HotkeyGetMode(id)` | State and effective mechanism |
| `HotkeyPressed(id)` | Poll; consumes the press |
| `HotkeyWait(id, timeout = -1)` | Blocks until pressed |

## Structures

| Structure | Fields |
| --- | --- |
| `TalosPoint` | `x`, `y` |
| `TalosSize` | `width`, `height` |
| `TalosRect` | `x`, `y`, `width`, `height` |
| `TalosImage` | `signature`, `width`, `height`, `stride`, `*pixels`, internal GDI fields |
| `TalosTemplate` | `signature`, `width`, `height`, `stride`, `*pixels`, `*image`, `useMask`, `maskColor`, `opaquePixels` |
| `TalosHit` | `x`, `y`, `width`, `height`, `score`, `index` |
| `TalosMacroEvent` | `time`, `type`, `button`, `vk`, `scan`, `x`, `y`, `info`, `reserved` |

## Constants

| Group | Values |
| --- | --- |
| Version | `#TALOS_VERSION$`, `#TALOS_NAME$` |
| Coordinates | `#COORD_SCREEN`, `#COORD_WINDOW`, `#COORD_CLIENT` |
| Buttons | `#MOUSE_LEFT`, `#MOUSE_RIGHT`, `#MOUSE_MIDDLE`, `#MOUSE_X1`, `#MOUSE_X2` |
| Click mode | `#CLICK_JUMP`, `#CLICK_MOVE` |
| Modifiers | `#MODKEY_CTRL`, `#MODKEY_SHIFT`, `#MODKEY_ALT`, `#MODKEY_WIN` |
| Hotkey modifiers | `#HK_ALT`, `#HK_CTRL`, `#HK_SHIFT`, `#HK_WIN` |
| Hotkey modes | `#HOTKEY_SOFT`, `#HOTKEY_HARD`, `#HOTKEY_AUTO` |
| DPI awareness | `#DPI_AWARENESS_NONE`, `_SYSTEM`, `_PER_MONITOR` |
| Matching | `#MATCH_CONTAINS`, `#MATCH_EXACT`, `#MATCH_STARTS_WITH`, `#MATCH_REGEX` |
| Log levels | `#LOG_DEBUG`, `#LOG_INFO`, `#LOG_WARN`, `#LOG_ERROR`, `#LOG_OFF` |
| Log targets | `#LOG_TO_FILE`, `#LOG_TO_CONSOLE`, `#LOG_TO_DEBUG`, `#LOG_TO_WINDOW` |
| Masks | `#MASK_DEFAULT` (`-1`), `#MASK_NONE` (`-2`) |
| Errors | `#ERR_OK` .. `#ERR_ACCESS` |
| Macros | `#MACRO_MAGIC`, `#MACRO_FILE_VERSION`, `#MACRO_EVENT_*` |

## Convenience macros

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
| `AG_CHECK(expression)` | Return `#False` when the expression fails |
