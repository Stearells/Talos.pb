# Input

## Mouse

Coordinates use the active coordinate mode (see
[Getting started](getting-started.md#coordinate-modes)).

| Function | Purpose |
| --- | --- |
| `MousePos(*pos)` | Read the cursor position |
| `MouseJump(x, y)` | Teleport the cursor |
| `MouseMove(x, y, interval = 0)` | Animated straight movement |
| `MouseMoveBezier(x, y, steps = 0, jitter = 0)` | Curved human-like movement |
| `MouseMoveRelative(dx, dy)` | Relative SendInput movement (games) |
| `MouseIn(x, y)` | Exact position check |
| `MouseClick(button, interval)` | Click at the current position |
| `MouseClickAt(x, y, button, mode)` | Move/jump to a point and click |
| `MouseClickRandom(x, y, radius, button)` | Click near a point |
| `MouseDoubleClick(button)` | Double click |
| `MouseDown(button)` / `MouseUp(button)` | Hold and release |
| `MouseScroll(delta, horizontal)` | Wheel event |
| `MouseJumpDrag(x, y, interval)` | Teleport, press, move, release |
| `MouseMoveDrag(x, y, interval)` | Smooth drag |

Buttons are `#MOUSE_LEFT`, `#MOUSE_RIGHT`, `#MOUSE_MIDDLE`, `#MOUSE_X1` and
`#MOUSE_X2`. Click modes are `#CLICK_JUMP` (teleport) and `#CLICK_MOVE`
(bezier movement).

```purebasic
MouseJump(400, 300)
MouseClick(#MOUSE_RIGHT)

MouseClickAt(900, 620, #MOUSE_LEFT, #CLICK_MOVE)
MouseClickRandom(900, 620, 6)          ; 6 px radius, left button

MouseScroll(120)                       ; up
MouseScroll(-120)                      ; down
MouseScroll(120, #True)                ; horizontal
```

`MouseMove()` paces frames with `SetMoveFps()` (default 60 Hz) and stops at
the target exactly. `MouseMoveBezier()` chooses a step count from the
distance when `steps = 0`; `jitter` adds a small random offset per frame.
Both are abortable.

Drag helpers call `MouseDown()` before moving and `MouseUp()` afterwards.
`interval` adds a pause before the drag begins and before release.

## Keyboard

```purebasic
KeyboardWrite("Hello, world")          ; Unicode, layout independent
KeyboardWriteUnicode("Привет")         ; same path, explicit name
KeyboardPress(#VK_RETURN)
KeyboardPressDirect(#VK_SPACE)         ; scan-code press for games
KeyboardDown(#VK_SHIFT)
KeyboardUp(#VK_SHIFT)
KeyboardHotKey(#VK_CONTROL, #VK_A)     ; Ctrl+A
KeyboardHotKey(#VK_CONTROL, #VK_SHIFT, #VK_END)
```

`KeyboardWrite()` injects `KEYEVENTF_UNICODE` characters. This bypasses the
keyboard layout and works with characters that have no virtual-key code. It is
the primary way to fill text fields.

`KeyboardPressDirect()` sends a scan code, which is what DirectInput-based
software usually sees. For normal applications use `KeyboardPress()`.

Modifier characters can also be combined with text:

```purebasic
KeyboardHotKeyUnicode(#MODKEY_CTRL, "a")
KeyboardHotKeyUnicode(#MODKEY_CTRL | #MODKEY_SHIFT, "A")
KeyboardHotKeyUnicode(#MODKEY_ALT, Chr($0416))   ; Ж
```

`KeyboardHotKeyUnicode()` maps the character through the active layout; if no
key produces it, it falls back to the Unicode path.

Check key state:

```purebasic
If KeyboardIsPressed(#VK_ESCAPE)
  RequestAbort()
EndIf
```

## Global hotkeys

`KeyboardHotKey()` types a combination into the foreground window. For a
combination that fires regardless of focus - an emergency stop, a pause - use a
global hotkey:

```purebasic
HotkeyRegister(1, #HK_CTRL | #HK_ALT, #VK_F12, #HOTKEY_SOFT)
If HotkeyPressed(1)
  RequestAbort()
EndIf
```

`#HK_*` modifiers are separate from the `#MODKEY_*` bits used by
`KeyboardHotKeyUnicode()`; see [Hotkeys](hotkeys.md) for both mechanisms, hard
mode and the poll/wait contract.

## Delays and pacing

```purebasic
SetKeyDelay(20)      ; default pause between characters and keys
SetMouseDelay(10)    ; default pause inside MouseClick()
SetMoveFps(90)       ; frames per second for MouseMove()
```

Functions with an `interval` parameter use the configured default when the
argument is `-1` (keyboard) or when `MouseClick()` receives `-1`. Passing an
explicit value overrides the default for that call.

Every internal delay goes through the abortable sleep helpers. Setting
`RequestAbort()` makes movement, typing and drags return `#ERR_ABORTED`.

## Focus

`SendInput` targets the foreground window and the focused control. Bring the
target forward first:

```purebasic
Define hWnd = WinExist("Untitled - Notepad")
If hWnd
  WinForceForeground(hWnd)
  Sleep(150)
  KeyboardWrite("typed into the active control")
EndIf
```

For background automation that must not steal focus, use the control
functions described in [Windows and controls](windows.md).

## DirectInput notes

- Use `MouseMoveRelative()` for relative axes; it does not depend on the
  cursor position.
- Use `KeyboardPressDirect()` for scan-code keys and `KeyboardDown()` /
  `KeyboardUp()` for holds.
- Many games ignore synthetic input when the process is not elevated or when
  the game runs with a higher integrity level. Run the automation at the same
  integrity level as the target.
- Raw Input and anti-cheat software may filter injected events; Talos uses
  the standard `SendInput` API and cannot bypass such protection.
