# Waits

All waits are synchronous, poll their condition in small abortable slices and
return `#False` / `0` with `#ERR_TIMEOUT` or `#ERR_ABORTED` on failure.

## Timeout rules

| Value | Behaviour |
| --- | --- |
| `-1` | Use `GetDefaultTimeout()` (default 5000 ms) |
| `0` | Check the condition once and return immediately |
| `> 0` | Keep checking for that many milliseconds |

`SetDefaultTimeout(ms)` changes the default for every wait function.

## Window waits

```purebasic
; Wait until a matching window exists. Returns its handle.
Define hWnd = WaitWindow("Setup", 10000)
If Not hWnd
  Debug "not found: " + LastErrorString()
EndIf

; Wait until a window becomes foreground. Returns #True/#False.
WaitActive("Setup", 3000)

; Wait until no matching window exists. Returns #True/#False.
WaitWindowClose("Setup", 15000)

; Restrict by child text as well.
WaitWindow("Setup", 5000, "Installing")
```

`WaitWindow()` uses the active title matching mode. Change it before the call
if exact or regex matching is required.

Because `WaitWindowClose()` is synchronous, the closing window must be able to
process its own messages. A window belonging to your process needs
`WindowEvent()` calls; use a loop or a thread for that.

## Pixel waits

```purebasic
; Wait until the screen pixel at (x, y) is red, +/- 8 per channel.
If WaitPixel(640, 360, $FF0000, 8, 5000)
  Debug "ready"
EndIf
```

The point is interpreted with the active coordinate mode. This is the
cheapest wait for progress bars and state indicators.

## Image waits

```purebasic
Define *template.TalosTemplate = LoadTemplateFromFile("ready.png")
Define x, y
If WaitImage(*template, 8, 10000, @x, @y)
  Debug "found at " + Str(x) + ", " + Str(y)
EndIf
FreeTemplate(*template)
```

`WaitImage()` captures the whole virtual desktop on every poll and searches
it with `ImageSearch()`. It returns screen coordinates in `*outX` / `*outY`,
even when the template itself was loaded from a file. Polling interval is
about 50 ms; for large templates or slow machines prefer waiting on a pixel
that changes first, then searching once.

The capture that produced the match is normally released. Pass a
`*outCapture.TalosImage` when the next step searches the same frame:

```purebasic
Define *frame.TalosImage = 0
If WaitImage(*template, 8, 10000, @x, @y, @*frame)
  Define hitX, hitY
  If ImageSearch(*frame, *secondTemplate, 4, @hitX, @hitY)
    ; both templates are in the same frame
  EndIf
  FreeCapture(*frame)          ; the caller owns it now
EndIf
```

On failure or timeout the output stays `0`, so there is never a dangling
pointer to free.

## Key waits

```purebasic
; Blocks until the key is reported down.
If WaitKey(#VK_F8, 5000)
  Debug "F8 pressed"
EndIf
```

Key state is read through `GetAsyncKeyState`, so it observes both physical
and synthetic keys. It does not consume the key.

## Cancellation

A pending abort ends every wait before the condition is evaluated:

```purebasic
RequestAbort()                       ; e.g. from a toolbar button
Define found = WaitWindow("Slow app", 30000)
; found = 0, LastError() = #ERR_ABORTED
ResetAbort()
```

This makes waits safe to use inside a UI thread that also offers a "Stop"
button, provided the button is handled by another thread or a timer that can
run while the wait is active. If the script itself must stay responsive,
poll the condition manually with `WinExist()` and `Sleep(50)` instead of
blocking.

## Choosing the right wait

| Situation | Function |
| --- | --- |
| A program starts | `WaitWindow` |
| An installer closes | `WaitWindowClose` |
| A dialog needs focus | `WaitActive` |
| A status light changes | `WaitPixel` |
| A button or icon appears | `WaitImage` |
| The user must press a key | `WaitKey` |

For multi-step conditions, combine waits with a small state machine:

```purebasic
If WaitWindow("Login", 5000)
  KeyboardWrite("user")
  KeyboardPress(#VK_TAB)
  KeyboardWrite("password")
  KeyboardPress(#VK_RETURN)
  If WaitWindow("Dashboard", 10000)
    LogInfo("logged in")
  EndIf
EndIf
```
