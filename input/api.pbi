; ============================================================================
;  Talos.pb - input public API
;
;  Mouse and keyboard automation built on SendInput, plus macro recording
;  through WH_KEYBOARD_LL / WH_MOUSE_LL hooks.
;  Included inside "DeclareModule Talos".
; ============================================================================

; ---------------------------------------------------------------------------
;  Mouse
; ---------------------------------------------------------------------------

; Writes the cursor position into *pos using the active coordinate mode.
Declare.i MousePos(*pos.TalosPoint)

; Teleports the cursor to (x, y).
Declare.i MouseJump(x, y)

; Moves the cursor along a straight line. The movement is paced at the
; configured frame rate and never uses a blocking Delay().
Declare.i MouseMove(x, y, interval = 0)

; Moves the cursor along a randomized cubic bezier curve. steps 0 selects a
; distance-based default; jitter adds a random offset in pixels per step.
Declare.i MouseMoveBezier(x, y, steps = 0, jitter = 0)

; Sends a relative movement through MOUSEEVENTF_MOVE (DirectInput friendly).
Declare.i MouseMoveRelative(dx, dy)

; Clicks the current cursor position.
Declare.i MouseClick(button = #MOUSE_LEFT, interval = -1)

; Moves to (x, y) and clicks. mode is #CLICK_JUMP or #CLICK_MOVE.
Declare.i MouseClickAt(x, y, button = #MOUSE_LEFT, mode = #CLICK_JUMP)

; Clicks a random point inside a circle around (x, y).
Declare.i MouseClickRandom(x, y, radius, button = #MOUSE_LEFT)

; Double clicks at the current position.
Declare.i MouseDoubleClick(button = #MOUSE_LEFT)

; Presses a mouse button without releasing it.
Declare.i MouseDown(button = #MOUSE_LEFT)

; Releases a mouse button previously pressed with MouseDown().
Declare.i MouseUp(button = #MOUSE_LEFT)

; Returns #True when the cursor is exactly at (x, y) in the active mode.
Declare.i MouseIn(x, y)

; Sends a wheel event. Positive delta scrolls up/away from the user;
; horizontal = #True sends a horizontal wheel event.
Declare.i MouseScroll(delta, horizontal = #False)

; Jumps to (x, y), presses the left button, then moves and releases.
Declare.i MouseJumpDrag(x, y, interval = 0)

; Smoothly moves to (x, y) while the left button is held.
Declare.i MouseMoveDrag(x, y, interval = 0)

; ---------------------------------------------------------------------------
;  Keyboard
; ---------------------------------------------------------------------------

; Types text through KEYEVENTF_UNICODE, bypassing the keyboard layout.
; This is the primary text entry function. interval -1 uses the key delay.
Declare.i KeyboardWrite(text.s, interval = -1)

; Explicit Unicode variant of KeyboardWrite().
Declare.i KeyboardWriteUnicode(text.s, interval = -1)

; Presses and releases a virtual key through SendInput.
Declare.i KeyboardPress(vKey, interval = -1)

; Presses and releases a key through its scan code (games and DirectInput).
Declare.i KeyboardPressDirect(vKey, interval = -1)

; Presses a key without releasing it.
Declare.i KeyboardDown(vKey)
; Releases a key previously pressed with KeyboardDown().
Declare.i KeyboardUp(vKey)

; Presses up to three keys while holding the previous ones.
Declare.i KeyboardHotKey(vKey1, vKey2, vKey3 = #PB_Ignore, interval = -1)

; Sends modifiers (bit mask #MODKEY_*) plus a character. The character is
; mapped to the active keyboard layout; unmappable characters fall back to
; the Unicode path.
Declare.i KeyboardHotKeyUnicode(modifiers, char.s, interval = -1)

; Returns #True while the key is physically or synthetically down.
Declare.i KeyboardIsPressed(vKey)

; ---------------------------------------------------------------------------
;  Macro recording and playback
; ---------------------------------------------------------------------------

; Starts recording keyboard and mouse events. Returns #False with #ERR_BUSY
; when a recording is already running, or #ERR_HOOK when the hooks fail.
Declare.i MacroRecordStart()

; Stops recording and writes the events to "file" (binary, versioned).
Declare.i MacroRecordStop(file.s)

; Replays a macro. speedFactor 1.0 keeps the original timing; 2.0 plays at
; double speed. Returns #False on error or abort.
Declare.i MacroPlay(file.s, speedFactor.f = 1.0)

; Returns #True while a recording is active.
Declare.i MacroIsRecording()

; Returns the number of events captured by the current or last recording.
Declare.i MacroEventCount()

; When enabled, events injected by Talos itself are recorded too. Mostly
; useful for self-tests; default is #False (real user input only).
Declare.i SetMacroRecordInjected(enabled)

; When enabled, mouse movement is recorded (can produce large files).
Declare.i SetMacroRecordMouseMove(enabled)

; ---------------------------------------------------------------------------
;  Global hotkeys
;
;  id identifies the combination in the range 1..$BFFF. modifiers is a
;  combination of #HK_ALT, #HK_CTRL, #HK_SHIFT and #HK_WIN; vKey is a
;  virtual-key code such as #VK_F12.
; ---------------------------------------------------------------------------

; Registers a combination. mode is #HOTKEY_SOFT (RegisterHotKey),
; #HOTKEY_HARD (low level hook that swallows the key) or #HOTKEY_AUTO
; (soft first, hard when the combination is taken). Returns #False with
; #ERR_BUSY, #ERR_INVALID_PARAM or #ERR_HOOK.
Declare.i HotkeyRegister(id, modifiers, vKey, mode = #HOTKEY_SOFT)

; Removes a registration.
Declare.i HotkeyUnregister(id)

; Removes every registration.
Declare.i HotkeyUnregisterAll()

; Returns #True while the ID is registered.
Declare.i HotkeyIsRegistered(id)

; Returns #HOTKEY_SOFT or #HOTKEY_HARD for an ID, or -1 with
; #ERR_NOT_FOUND. #HOTKEY_AUTO always resolves to one of the two.
Declare.i HotkeyGetMode(id)

; Returns #True when the combination was pressed since the previous call and
; resets the pending counter. Presses that arrive between polls collapse into
; one #True.
Declare.i HotkeyPressed(id)

; Waits until the combination is pressed. Returns #False with #ERR_TIMEOUT
; or #ERR_ABORTED.
Declare.i HotkeyWait(id, timeout = -1)
