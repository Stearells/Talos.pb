; ============================================================================
;  Talos.pb - screen and timing public API
;  Included inside "DeclareModule Talos".
; ============================================================================

; ---------------------------------------------------------------------------
;  Screen
; ---------------------------------------------------------------------------

; Returns the number of desktop monitors.
Declare.i ScreenCount()

; Writes the upper-left corner of a monitor into *pos. Monitor 0 is the
; primary display. Returns #True on success.
Declare.i ScreenLocate(*pos.TalosPoint, screen = 0)

; Writes the size of a monitor into *size. Returns #True on success.
Declare.i ScreenSize(*size.TalosSize, screen = 0)

; Writes the bounding rectangle of the whole virtual desktop into *rect.
Declare.i ScreenGetRect(*rect.TalosRect)

; Returns the primary monitor's width.
Declare.i ScreenGetWidth()

; Returns the primary monitor's height.
Declare.i ScreenGetHeight()

; ---------------------------------------------------------------------------
;  Timing
; ---------------------------------------------------------------------------

; Monotonic millisecond counter. Never wraps in practice.
Declare.q NowMs()

; High precision sleep. Used internally for frame pacing and macro playback;
; exposed for advanced scripts. Returns #True when the delay completed and
; #False when aborted.
Declare.i PreciseSleep(ms)

; ---------------------------------------------------------------------------
;  Clipboard
; ---------------------------------------------------------------------------

; Writes Unicode text to the clipboard. Returns #True on success, or #False
; with #ERR_BUSY when another process keeps the clipboard locked.
Declare.i ClipboardSetText(text.s)

; Returns the Unicode text on the clipboard, or "" when it holds no text.
Declare.s ClipboardGetText()

; Copies a capture to the clipboard as a bitmap (CF_DIB/CF_DIBV5).
Declare.i ClipboardSetImage(*img)

; Returns the bitmap on the clipboard as a new surface, or 0 with
; #ERR_NOT_FOUND when the clipboard holds no image. Free it with FreeCapture().
Declare.i ClipboardGetImage()

; Removes all clipboard content.
Declare.i ClipboardClear()

; Returns the clipboard sequence number, which changes on every modification.
Declare.i ClipboardSequence()

; Waits until the clipboard changes. sequence < 0 samples the current value
; first, so a later change is always observed; pass a value captured earlier
; with ClipboardSequence() to wait relative to that point in time. The optional
; *outSequence.Integer receives the new sequence number.
Declare.i ClipboardWaitChange(timeout = -1, sequence = -1, *outSequence.Integer = 0)

; ---------------------------------------------------------------------------
;  Processes
; ---------------------------------------------------------------------------

; Starts a program (or a document) and returns its process ID.
Declare.i Run(exe.s, args.s = "", workingDir.s = "")

; Starts a program and waits for it. Returns the exit code. timeout < 0 waits
; without a limit; when the timeout expires the process is terminated and the
; call returns #False with #ERR_TIMEOUT.
Declare.i RunWait(exe.s, args.s = "", timeout = -1, workingDir.s = "")

; Returns #True while the process exists.
Declare.i ProcessExists(pid)

; Terminates a process. The current process is rejected with
; #ERR_INVALID_PARAM.
Declare.i ProcessClose(pid)

; Returns the executable file name, e.g. "notepad.exe", or "" with an error.
Declare.s ProcessGetName(pid)

; Returns the full executable path, or "" with an error.
Declare.s ProcessGetPath(pid)

; Waits until a process has exited.
Declare.i WaitProcessClose(pid, timeout = -1)

; ---------------------------------------------------------------------------
;  DPI
; ---------------------------------------------------------------------------

; Enables or disables the automatic DPI awareness request. Call it before the
; first Talos function; disabling later cannot undo the awareness of the
; process. Returns #True.
Declare.i SetDpiAuto(enabled)

; Returns whether the automatic request is enabled.
Declare.i GetDpiAuto()

; Returns the awareness Windows assigned (#DPI_AWARENESS_*).
Declare.i GetDpiAwareness()

; Returns the scale of the monitor that owns hWnd, or of the monitor under the
; cursor when hWnd is 0. 1.0 means 100%.
Declare.f GetDpiScale(hWnd = 0)

; Converts logical (96 DPI) pixels to physical pixels.
Declare.i LogicalToPhysical(x, y, *outX.Integer, *outY.Integer, hWnd = 0)

; Converts physical pixels to logical (96 DPI) pixels.
Declare.i PhysicalToLogical(x, y, *outX.Integer, *outY.Integer, hWnd = 0)
