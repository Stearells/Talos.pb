# Windows and controls

## Title matching

Window lookup is controlled by a global pattern mode:

| Mode | Meaning |
| --- | --- |
| `#MATCH_CONTAINS` | Title contains the pattern. Default. |
| `#MATCH_EXACT` | Title equals the pattern. |
| `#MATCH_STARTS_WITH` | Title starts with the pattern. |
| `#MATCH_REGEX` | Pattern is a regular expression. |

```purebasic
SetTitleMatchMode(#MATCH_EXACT)
Define hWnd = WinExist("Untitled - Notepad")

SetTitleMatchMode(#MATCH_REGEX)
hWnd = WinExist(".* - Notepad$")
```

Matching is case-insensitive unless the second argument is `#True`:

```purebasic
SetTitleMatchMode(#MATCH_CONTAINS, #True)   ; case sensitive
```

`SetTitleMatchMode()` returns the previous mode, which makes temporary
changes easy:

```purebasic
Define previous = SetTitleMatchMode(#MATCH_EXACT)
; ...
SetTitleMatchMode(previous)
```

An invalid regular expression sets `#ERR_INVALID_PARAM`; no window found sets
`#ERR_NO_WINDOW`.

## Finding windows

```purebasic
Define hWnd = WinExist("Calculator")          ; any matching window
Define active = WinActive("Calculator")       ; only when foreground
Define byClass = WinFindByClass("Notepad")
Define byPid = WinFindByPID(GetCurrentProcessId_())
Define checked = WinFindByHwnd(hWnd)          ; 0 when the handle is invalid
```

`WinExist()` also accepts an optional control-text argument. The text is
matched with the active title mode, like the `WinText` parameter in
AutoHotkey: it is enough when any descendant control has a matching caption.

```purebasic
WinExist("Setup", "Install")   ; title matches and some child text matches
```

## Reading properties

```purebasic
Define title.s = WinGetTitle(hWnd)
Define class.s = WinGetClass(hWnd)
Define pid = WinGetPID(hWnd)

If WinIsVisible(hWnd) And Not WinIsMinimized(hWnd)
  ; ...
EndIf
```

All property functions return `""` / `0` / `#False` for invalid handles and
set `#ERR_NO_WINDOW`.

## Managing windows

```purebasic
WinActivate(hWnd)
WinForceForeground(hWnd)       ; works across processes
WinMove(hWnd, 100, 100, 800, 600)
WinMinimize(hWnd)
WinMaximize(hWnd)
WinRestore(hWnd)
WinClose(hWnd)                 ; posts WM_CLOSE
```

`WinMove()` accepts `#PB_Ignore` for values that should not change:

```purebasic
WinMove(hWnd, #PB_Ignore, #PB_Ignore, 1024, 768)   ; resize only
```

Rectangles:

```purebasic
Define windowRect.TalosRect
Define clientRect.TalosRect
WinGetPos(hWnd, @windowRect)         ; frame, screen coordinates
WinGetClientRect(hWnd, @clientRect)  ; client area, screen coordinates
WinGetRect(hWnd, @windowRect)        ; alias of WinGetPos()
```

`WinGetClientRect()` reports the client origin in `x`/`y` and the client size
in `width`/`height`. Add the origin when converting a client-area capture
back to desktop coordinates.

`WinForceForeground()` temporarily attaches to the foreground thread's input
queue, which is the reliable way to focus a window owned by another process.
It is the recommended call before sending input.

## Controls

Controls are child windows. They can be driven without activating the
parent window by posting messages:

```purebasic
Define edit = ControlGetHandle(hWnd, "Edit")
If edit
  ControlSetText(hWnd, edit, "hello")
  ControlSend(hWnd, edit, " world", 20)   ; 20 ms between characters

  Define text.s = ControlGetText(hWnd, edit)
  Define rect.TalosRect
  ControlGetRect(hWnd, edit, @rect)
EndIf
```

`ControlGetHandle()` matches the class name (case-insensitively) and the text
with the active title mode. Passing both an empty class and empty text is invalid.
Calling it with a class that does not exist sets `#ERR_NOT_FOUND`.

`ControlClick()` posts button messages directly to the control:

```purebasic
ControlClick(hWnd, button, #MOUSE_LEFT)             ; center
ControlClick(hWnd, button, #MOUSE_LEFT, 10, 12)     ; client coordinates
ControlClick(hWnd, button, #MOUSE_LEFT, -1, -1, 2)  ; double click
```

Notes:

- Background control messages work for standard Win32 controls (Edit,
  Button, ListBox, ...). Custom controls may ignore them.
- `ControlSend()` posts `WM_CHAR`; it does not use the keyboard layout. Its
  `charDelay` adds an abortable pause between characters.
- `ControlGetText()` uses `WM_GETTEXT` with a fallback to `GetWindowText`.
- All control functions validate both the parent and the control handle.

## Common pattern: fill a form in the background

```purebasic
Define hWnd = WinExist("Registration")
If Not hWnd
  Debug "window not found"
  End
EndIf

Define nameField = ControlGetHandle(hWnd, "Edit", "")
Define submit = ControlGetHandle(hWnd, "Button", "Register")

If nameField And submit
  WinActivate(hWnd)
  ControlSetText(hWnd, nameField, "Talos user")
  ControlClick(hWnd, submit)
EndIf
```

If a control has no text (many Edit fields do not), pass only the class name.
When several controls share the class, use the control's text to pick one, or
enumerate class names with the Win32 API and pass the handle directly.

## Foreground versus background input

| Approach | Needs focus | Works with custom controls | Typical use |
| --- | --- | --- | --- |
| `KeyboardWrite`, `MouseClick` | Yes | Yes | Games, browsers, anything |
| `ControlSend`, `ControlSetText` | No | Standard controls only | Forms, unattended automation |

Foreground input is more compatible; background input is less intrusive and
keeps working when the window is partly covered.
