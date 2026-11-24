# Talos.pb cheat sheet

```purebasic
XIncludeFile "Talos.pbi"
UseModule Talos
```

## Errors

```purebasic
If Not WinActivate(hWnd)
  Debug ErrorName(LastError()) + ": " + LastErrorString()
EndIf
ClearError()
```

## Configuration

```purebasic
SetCoordMode(#COORD_CLIENT)
SetTargetWindow(hWnd)          ; 0 = foreground window
SetMouseDelay(10)
SetKeyDelay(20)
SetDefaultTimeout(5000)
SetMoveFps(60)
```

## Capture

```purebasic
Define *img.TalosImage = CaptureScreen(0, 0, 800, 600)
Define *win.TalosImage = CaptureWindow(hWnd)
Define *client.TalosImage = CaptureWindowClient(hWnd)
Define *file.TalosImage = CaptureLoad("shot.png")
Define *blank.TalosImage = CaptureCreate(320, 200)
FreeCapture(*img)
```

## Exporting

```purebasic
Define imageID = CaptureToImage(*img)          ; surface -> PB image
CaptureToImage(*img, #Preview)                 ; reuse or resize an image
CaptureSave(*img, "shot.png")                  ; PNG/BMP/JPG by extension
CaptureSave(*img, "raw.bmp", #PB_ImagePlugin_BMP)
```

## Pixels

```purebasic
Define x, y
If PixelSearch(*img, $FF0000, 8, @x, @y)
  Debug Str(x) + ", " + Str(y)
EndIf

PixelSearchRegion(*img, 100, 100, 300, 200, $00FF00, 0, @x, @y)

NewList hits.TalosHit()
PixelSearchAll(*img, $FF0000, 0, hits(), 1, -1, 100)

SetPixelAt(*img, 10, 10, $FFFFFF)
Define color = GetPixelAt(*img, 10, 10)
CaptureFill(*img, $101820)
```

## Templates

```purebasic
Define *tpl.TalosTemplate = LoadTemplateFromFile("button.png")
Define *tpl2.TalosTemplate = CreateTemplate(*img)
Define *tpl3.TalosTemplate = LoadTemplateFromImage(imageID)

FreeTemplate(*tpl)
```

## Image search

```purebasic
Define x, y
Define score.f
If ImageSearch(*haystack, *tpl, 8, @x, @y, 95.0, @score)
  Debug "score " + StrF(score, 1)
EndIf

NewList hits.TalosHit()
ImageSearchAll(*haystack, *tpl, 0, hits(), 95.0, 50)

Dim templates.i(1)
templates(0) = *tpl
templates(1) = *tpl2
Define index
ImageSearchAny(*haystack, templates(), 8, @x, @y, @index, 95.0)
```

## Mouse

```purebasic
MouseJump(400, 300)
MouseMove(500, 350)
MouseMoveBezier(500, 350, 20, 1)
MouseMoveRelative(10, -5)

MouseClick(#MOUSE_LEFT)
MouseClickAt(500, 350, #MOUSE_LEFT, #CLICK_MOVE)
MouseClickRandom(500, 350, 6)
MouseDoubleClick()
MouseScroll(120)
MouseScroll(120, #True)

MouseDown(#MOUSE_LEFT) : MouseUp(#MOUSE_LEFT)
```

## Keyboard

```purebasic
KeyboardWrite("Hello")
KeyboardWriteUnicode("Привет")
KeyboardPress(#VK_RETURN)
KeyboardPressDirect(#VK_SPACE)

KeyboardDown(#VK_SHIFT)
KeyboardUp(#VK_SHIFT)

KeyboardHotKey(#VK_CONTROL, #VK_A)
KeyboardHotKeyUnicode(#MODKEY_CTRL | #MODKEY_SHIFT, "A")
```

## Windows

```purebasic
SetTitleMatchMode(#MATCH_CONTAINS)   ; EXACT, STARTS_WITH, REGEX
Define hWnd = WinExist("Notepad")
Define active = WinActive("Notepad")

WinActivate(hWnd)
WinForceForeground(hWnd)
WinMove(hWnd, 100, 100, 800, 600)
WinMinimize(hWnd)
WinMaximize(hWnd)
WinRestore(hWnd)
WinClose(hWnd)

Define rect.TalosRect
WinGetPos(hWnd, @rect)
WinGetClientRect(hWnd, @rect)
```

## Controls

```purebasic
Define edit = ControlGetHandle(hWnd, "Edit")
ControlSetText(hWnd, edit, "text")
ControlSend(hWnd, edit, " more", 20)
Define text.s = ControlGetText(hWnd, edit)
ControlClick(hWnd, edit, #MOUSE_LEFT)
```

## Clipboard

```purebasic
ClipboardSetText("hello")
Define text.s = ClipboardGetText()

Define *img.TalosImage = CaptureScreen(0, 0, 640, 480)
ClipboardSetImage(*img)
FreeCapture(*img)

Define *pasted.TalosImage = ClipboardGetImage()
ClipboardClear()

Define before = ClipboardSequence()
ClipboardWaitChange(3000, before)
```

## Processes

```purebasic
Define pid = Run("notepad.exe")
Define code = RunWait("cmd.exe", "/c exit 7")   ; 7, not #False
If ProcessExists(pid)
  Define name.s = ProcessGetName(pid)
  Define path.s = ProcessGetPath(pid)
  ProcessClose(pid)
  WaitProcessClose(pid, 3000)
EndIf
```

`RunWait()` uses `-1` for "no timeout"; an explicit timeout kills the process
and returns `#ERR_TIMEOUT`.

## Global hotkeys

```purebasic
HotkeyRegister(1, #HK_CTRL | #HK_ALT, #VK_F12, #HOTKEY_SOFT)
HotkeyRegister(2, #HK_CTRL, #VK_ESCAPE, #HOTKEY_HARD)   ; swallow it

If HotkeyPressed(1)
  RequestAbort()
EndIf

If HotkeyWait(2, 30000)
  Debug "stop requested"
EndIf

HotkeyUnregisterAll()
```

## DPI

```purebasic
Debug GetDpiAwareness()          ; NONE, SYSTEM, PER_MONITOR
Debug GetDpiScale()              ; 1.0 = 100%

Define px, py
LogicalToPhysical(320, 240, @px, @py, hWnd)
PhysicalToLogical(px, py, @px, @py, hWnd)
```

## Waits

```purebasic
Define hWnd = WaitWindow("Setup", 10000)
WaitWindowClose("Setup", 15000)
WaitActive("Setup", 3000)
WaitPixel(640, 360, $FF0000, 8, 5000)
WaitImage(*tpl, 8, 10000, @x, @y)

; Keep the frame that matched and search it again for free.
Define *frame.TalosImage = 0
WaitImage(*tpl, 8, 10000, @x, @y, @*frame)
If *frame
  FreeCapture(*frame)
EndIf

WaitKey(#VK_F8, 5000)
```

## Abort

```purebasic
RequestAbort()
If AbortRequested()
  Debug "stopping"
EndIf
ResetAbort()
```

## Macros

```purebasic
MacroRecordStart()
; ... user input ...
MacroRecordStop("macro.bin")

MacroPlay("macro.bin")
MacroPlay("macro.bin", 2.0)
```

## Logging

```purebasic
SetLoggerLevel(#LOG_DEBUG)
SetLoggerTarget(#LOG_TO_FILE | #LOG_TO_CONSOLE)
SetLogFile("app.log")

LogDebug("debug")
LogInfo("info")
LogWarn("warn")
LogError("error")
```

## Lifecycle

```purebasic
Shutdown()     ; safe to call repeatedly; the next call reinitializes
```

## Notes

- Always `FreeCapture()` and `FreeTemplate()` when done.
- A `*outCapture` from `WaitImage()` belongs to the caller once it returns `#True`.
- Colors are `$RRGGBB`; alpha is ignored.
- `timeout = -1` uses the default timeout, `0` checks once.
- Long operations return `#ERR_ABORTED` after `RequestAbort()`.
- `LastError()` is thread-local, so worker threads keep their own code.
- Use `ControlSetText` / `ControlSend` for background input; use
  `KeyboardWrite` / `MouseClick` when the target needs real focus.
