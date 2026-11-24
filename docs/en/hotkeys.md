# Global hotkeys

A hotkey is a combination that fires even when the script's own window is not
focused - typically the emergency stop of an automation. Talos supports two
mechanisms that share one table, one ID space and one poll/wait API.

| Mechanism | How | Use when |
| --- | --- | --- |
| `#HOTKEY_SOFT` | `RegisterHotKey()` | The default. Cheap, no hook, the key never reaches the focused application |
| `#HOTKEY_HARD` | `WH_KEYBOARD_LL` hook | The combination is claimed by another program, or it must be swallowed before any application sees it |
| `#HOTKEY_AUTO` | Soft first, hard as fallback | You do not care which mechanism wins |

Both mechanisms are serviced by a dedicated pump thread that owns a
message-only window and the hook. Presses are counted there, so they are not
lost while your main thread is busy capturing or waiting.

## Registering

```purebasic
TalosInit()

If Not HotkeyRegister(1, #HK_CTRL | #HK_ALT, #VK_F12, #HOTKEY_SOFT)
  Debug LastErrorString()
EndIf
```

| Function | Notes |
| --- | --- |
| `HotkeyRegister(id, modifiers, vKey, mode = #HOTKEY_SOFT)` | Registers a combination |
| `HotkeyUnregister(id)` | Removes one registration |
| `HotkeyUnregisterAll()` | Removes everything |
| `HotkeyIsRegistered(id)` | `#True` while the ID is active |
| `HotkeyGetMode(id)` | Returns `#HOTKEY_SOFT` or `#HOTKEY_HARD` |
| `HotkeyPressed(id)` | Non-blocking check, consumes the press |
| `HotkeyWait(id, timeout = -1)` | Blocks until pressed |

- `id` is yours: any number from `1` to `$BFFF`. A duplicate ID is rejected
  with `#ERR_BUSY`; unregister it first to rebind the combination.
- The same combination under a second ID is rejected with `#ERR_BUSY`: a hard
  registration would swallow the key before the soft one could see it.
- `modifiers` combines `#HK_ALT`, `#HK_CTRL`, `#HK_SHIFT` and `#HK_WIN`. Bits
  match the WinAPI `MOD_*` values, so they are interchangeable.
- `vKey` is a virtual-key code such as `#VK_F12`, `#VK_ESCAPE` or `#VK_SPACE`.
  A modifier on its own is not a valid `vKey`.
- The maximum number of simultaneous registrations is 64.

## Polling and waiting

`HotkeyPressed()` returns `#True` at most once per press: it remembers the
last counted press. Several presses that arrive between two polls collapse into
a single `#True`, which is what a toggle or an emergency stop wants.

```purebasic
Repeat
  If HotkeyPressed(1)
    RequestAbort()
  EndIf
  ; ... do work ...
ForEver
```

`HotkeyWait()` blocks and honours the usual timeout contract: `-1` uses
`SetDefaultTimeout()`, an explicit value is a limit in milliseconds, and
`RequestAbort()` from another thread returns `#ERR_ABORTED`.

```purebasic
Assert(HotkeyRegister(2, #HK_CTRL, #VK_ESCAPE, #HOTKEY_HARD))
If HotkeyWait(2, 30000)
  Debug "the operator asked to stop"
Else
  Debug LastErrorString()            ; #ERR_TIMEOUT
EndIf
```

There are no callbacks on purpose: a callback would run on the pump thread,
where touching GUI or capture state is unsafe. Polling and waiting keep the
consumer on its own thread.

## Errors

| Code | When |
| --- | --- |
| `#ERR_INVALID_PARAM` | ID out of range, `vKey` not `1..255`, bad modifier bits or mode |
| `#ERR_BUSY` | The ID is already used, or the combination is owned by another process and hard mode is impossible |
| `#ERR_HOOK` | The pump thread or the low-level hook could not be created |
| `#ERR_NOT_FOUND` | The ID is not registered |
| `#ERR_TIMEOUT` / `#ERR_ABORTED` | `HotkeyWait()` gave up |

A soft registration fails with `#ERR_BUSY` when another program already owns
the combination (Windows reports `ERROR_HOTKEY_ALREADY_REGISTERED`, 1409).
`#HOTKEY_AUTO` turns that exact failure into a hook-based registration, which
is why `HotkeyGetMode()` exists - it tells you what actually happened.

## Hard mode details

The hook is installed when the pump thread starts and stays installed until
`Shutdown()`. In hard mode the key-down and the matching key-up are both
swallowed, so the focused application never receives a stuck modifier.

Limitations:

- Modifier state is tracked from the hook's own event stream, because
  `GetAsyncKeyState()` is not yet updated when a low-level hook runs. A
  modifier that was already held before `HotkeyRegister()` is not seen - press
  it again.
- A low-level hook runs on the thread that installed it. If the pump thread is
  blocked (it should never be), input is delayed system-wide.
- Because the key is swallowed, hard mode also blocks the combination from
  every other application, not only from the active one.

## Shutdown

`Shutdown()` unregisters every combination, removes the hook and stops the pump
thread. Registering again after `Shutdown()` restarts the thread.

## See also

- [System services](system.md) - clipboard, DPI and processes
- [Getting started](getting-started.md) - `RequestAbort()` and the error model
